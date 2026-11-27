local guard=require('guard')
return 'local api=(function()\n'..guard..'\nend)()\n'..[==[
local prior=rawget(_G,'__AZURLUA_UID_DISPLAY')
assert(not prior,'UID render handler already installed')
local U=CS.UnityEngine
local tmpType=typeof(CS.TMPro.TMP_Text)
local textType=typeof(U.UI.Text)
local canvasType=typeof(U.Canvas)
local state={mode='original',value='123456789',targets={},known={},names={},nameKnown={},ownIds={},roots={},dirty=true,calls=0,changes=0,scans=0,totalMs=0,maxMs=0}
local function alive(o)return L_CommonUtil.isValid(o)end
local guard=api.new(function(o,k)return o[k]end,function(o,k,v)o[k]=v;state.changes=state.changes+1 end,alive,function(o)return o:GetInstanceID()end)
local function validateName(mode,value)
 assert(mode=='original' or mode=='custom','Invalid player-name mode')
 if mode=='custom' then local count=type(value)=='string' and utf8.len(value);assert(count and count>=1 and count<=32 and not value:find('[%z\1-\31\127<>]') and value:find('%S'),'Invalid display name') end
end
local nameGuard=api.new(function(o,k)return o[k]end,function(o,k,v)o[k]=v end,alive,function(o)return o:GetInstanceID()end,function(_,value)return value end,validateName)
local function uidName(name)
 local n=name:lower():gsub('[%s_%-]','')
 return n=='uid' or n=='txtuid' or n=='textuid' or n=='uidtext' or n=='uidvalue' or n=='uidnum' or n=='txtuidvalue' or n=='playeruid' or n=='textplayeruid' or n=='txtplayeruid' or n=='txtplayerid' or n=='textplayerid' or n=='playeridtext' or n=='playerid'
end
local function uidText(value)
 return value:match('^[Uu][Ii][Dd]%s*:') or value:match('^[Uu][Ii][Dd]%s*：') or value:match('^[Uu][Ii][Dd]%s+%d')
end
local function photoUid(text)
 if text.name~='txt_playerLevel' then return false end
 local parent=text.transform.parent
 return parent and parent.name=='playerInfo' and parent.parent and parent.parent.name=='extraDisplay'
end
local function add(text)
 local id=text:GetInstanceID();local old=state.known[id]
 if old and alive(old) then return end
 state.known[id]=text;state.targets[#state.targets+1]=text
end
local function isPlayerName(text)
 local n=text.name:lower():gsub('_','')
 if n~='txtname' and n~='txtplayername' and n~='textplayername' and n~='playername' then return false end
 local path=text.name;local parent=text.transform
 for i=1,16 do parent=parent.parent;if not parent then break end;path=parent.name..'/'..path end
 local lower=path:lower()
 if lower:find('/module_base_info/bg/txt_name',1,true) then return true end
 if n~='txtname' and (lower:find('pagephoto',1,true) or lower:find('/capturearea/playerinfo/',1,true) or lower:find('/extradisplay/playerinfo/',1,true)) then return true end
 if lower:find('pageplayercard',1,true) and not lower:find('list_',1,true) and not lower:find('cellhero',1,true) and not lower:find('cellpet',1,true) then return true end
 return false
end
local function inspect(root)
 for _,typ in ipairs({tmpType,textType}) do
  local texts=root:GetComponentsInChildren(typ,true)
  for i=0,texts.Length-1 do
   local text=texts[i]
   if alive(text) then
    local value=text.text or '';local id=text:GetInstanceID()
    if text.name=='txt_uid' and uidText(value) and not state.known[id] then local digits=value:match('%d+');if digits then state.ownIds[digits]=true end end
    if (state.known[id] and alive(state.known[id])) or uidName(text.name) or photoUid(text) or uidText(value) or state.ownIds[value] then add(text) end
    if isPlayerName(text) and not (state.nameKnown[id] and alive(state.nameKnown[id])) then state.nameKnown[id]=text;state.names[#state.names+1]=text end
   end
  end
 end
end
function state.scan()
 if state.bindPages then state.bindPages() end
 local canvases=U.Resources.FindObjectsOfTypeAll(canvasType);local roots={}
 for i=0,canvases.Length-1 do local canvas=canvases[i]
  if alive(canvas) and canvas.isActiveAndEnabled and canvas.gameObject.scene:IsValid() then
   local root=canvas.rootCanvas;if alive(root) then
    local id=root:GetInstanceID();local row=roots[id]
    if not row then row={object=root,ids={},count=0};roots[id]=row end
    row.ids[canvas:GetInstanceID()]=true;row.count=row.count+1
   end
  end
 end
 for id,row in pairs(roots) do
  local previous=state.roots[id];row.hierarchy=row.object.transform.hierarchyCount
  local dirty=state.dirty or not previous or not alive(previous.object) or previous.hierarchy~=row.hierarchy or previous.count~=row.count
  if not dirty then for canvasId in pairs(row.ids) do if not previous.ids[canvasId] then dirty=true;break end end end
  if dirty then inspect(row.object.transform);state.scans=state.scans+1 end
 end
 state.roots=roots;state.dirty=false
 local live={};for _,text in ipairs(state.targets) do if alive(text) then live[#live+1]=text end end;state.targets=live
 for id,text in pairs(state.known) do if not alive(text) then state.known[id]=nil end end
 local names={};for _,text in ipairs(state.names) do if alive(text) then names[#names+1]=text end end;state.names=names
 for id,text in pairs(state.nameKnown) do if not alive(text) then state.nameKnown[id]=nil end end
 nameGuard.apply(state.names,state.name and 'custom' or 'original',state.name or '')
 return guard.apply(state.targets,state.mode,state.value)
end
local function refresh()
 if state.disposed or state.error then return end
 local start=U.Time.realtimeSinceStartupAsDouble
 local ok,err=pcall(state.scan)
 local duration=(U.Time.realtimeSinceStartupAsDouble-start)*1000
 state.calls=state.calls+1;state.totalMs=state.totalMs+duration;state.maxMs=math.max(state.maxMs,duration)
 if not ok then state.error=tostring(err);pcall(guard.restore);pcall(nameGuard.restore) end
end
function state.configure(mode,value,name)
 api.validate(mode,value);validateName(name and 'custom' or 'original',name or '')
 state.mode=mode;state.value=value;state.name=name;state.dirty=true;refresh();assert(not state.error,state.error)
end
-- Synchronous render events cover newly created photo canvases before batching.
state.before=refresh;state.after=refresh
U.Canvas.preWillRenderCanvases('+',state.before)
local ok,err=pcall(function()U.Canvas.willRenderCanvases('+',state.after)end)
if not ok then U.Canvas.preWillRenderCanvases('-',state.before);error(err)end
state.hooks={}
local function wrap(owner,name,before,after)
 for _,hook in ipairs(state.hooks) do if hook.owner==owner and hook.name==name then return end end
 local original=owner[name]
 local rawOriginal=rawget(owner,name)
 if type(original)=='function' then
  local wrapped=function(...)
   if before then state.dirty=true;refresh() end
   local result=table.pack(original(...))
   if after then state.dirty=true;refresh() end
   return table.unpack(result,1,result.n)
  end
  rawset(owner,name,wrapped);state.hooks[#state.hooks+1]={owner=owner,name=name,original=rawOriginal,wrapped=wrapped}
 end
end
local loadedPageSpecs={
 {'ui.pages.playerCard.pagePlayerCard','preOpen','initInfo','show'},
 {'ui.pages.chat.pagePlayerDetailInfo','preOpen','refreshPageView'},
 {'ui.pages.photo.pagePhotoPreview','initPlayerInfo','copyRoot','initCaptureCanvas','preOpen','show'},
}
local function bindLoadedOwners()
 local photo=package.loaded['ui.manager.photo.photoManager']
 if photo then for _,name in ipairs({'capture','captureUI'}) do wrap(photo,name,true,false) end end
 if type(L_PhotoManager)=='table' then for _,name in ipairs({'capture','captureUI'}) do wrap(L_PhotoManager,name,true,false) end end
 for _,entry in ipairs(loadedPageSpecs)do
  local owner=package.loaded[entry[1]]
  if type(owner)=='table'then for i=2,#entry do wrap(owner,entry[i],false,true)end end
 end
end
bindLoadedOwners()
function state.bindPages()
 bindLoadedOwners()
 for _,spec in ipairs({{'pagePlayerCard','initInfo','preOpen'},{'pagePhotoPreview','initPlayerInfo','copyRoot','initCaptureCanvas','saveWithRt','saveTexture'},{'pagePhotoPreviewFull','initPlayerInfo','copyRoot','initCaptureCanvas','saveWithRt','saveTexture'}}) do
  local page=L_UI and L_UI:getPage(spec[1])
  if type(page)=='table' then
   for i=2,#spec do wrap(page,spec[i],true,true) end
  end
 end
end
function state.dispose()
 state.disposed=true
 U.Canvas.preWillRenderCanvases('-',state.before)
 U.Canvas.willRenderCanvases('-',state.after)
 for i=#state.hooks,1,-1 do local hook=state.hooks[i];if rawget(hook.owner,hook.name)==hook.wrapped then rawset(hook.owner,hook.name,hook.original) end end
 guard.restore();nameGuard.restore();state.targets={};state.known={};state.names={};state.nameKnown={};state.ownIds={};state.roots={}
 if rawget(_G,'__AZURLUA_UID_DISPLAY')==state then rawset(_G,'__AZURLUA_UID_DISPLAY',nil) end
end
rawset(_G,'__AZURLUA_UID_DISPLAY',state)
return true
]==]
