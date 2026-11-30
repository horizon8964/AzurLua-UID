local guard=require('guard')
return 'local api=(function()\n'..guard..'\nend)()\n'..[==[
local prior=rawget(_G,'__AZURLUA_UID_DISPLAY')
assert(not prior,'UID render handler already installed')
local U=CS.UnityEngine
local tmpType=typeof(CS.TMPro.TMP_Text)
local textType=typeof(U.UI.Text)
local canvasType=typeof(U.Canvas)
local state={mode='original',value='123456789',targets={},known={},names={},nameKnown={},ownIds={},roots={},dirty=true,calls=0,changes=0,scans=0,totalMs=0,maxMs=0,discoveries=0,nextDiscovery=0,nextBind=0,depth=0,discoveryMode='compatibility'}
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
local function compact(objects)
 local count=0;for _,object in ipairs(objects)do if alive(object)then count=count+1;objects[count]=object end end
 for i=#objects,count+1,-1 do objects[i]=nil end
end
function state.scan(full)
 state.discoveries=state.discoveries+1
 local canvases=U.Resources.FindObjectsOfTypeAll(canvasType);local roots={}
 for i=0,canvases.Length-1 do local canvas=canvases[i]
  if alive(canvas) and canvas.isActiveAndEnabled and canvas.gameObject.scene:IsValid() then
   local root=canvas.rootCanvas;if alive(root) then
    local id=root:GetInstanceID();local row=roots[id]
    if not row then row={object=root,ids={},count=0};roots[id]=row end
    row.ids[canvas:GetInstanceID()]=canvas;row.count=row.count+1
   end
  end
 end
 for id,row in pairs(roots) do
  local previous=state.roots[id]
  if full or not previous or not alive(previous.object)then inspect(row.object.transform);state.scans=state.scans+1
  else
   for canvasId,canvas in pairs(row.ids)do
    if not previous.ids[canvasId]or not alive(previous.ids[canvasId])then inspect(canvas.transform);state.scans=state.scans+1 end
   end
  end
 end
 state.roots=roots;state.dirty=false
 compact(state.targets)
 for id,text in pairs(state.known) do if not alive(text) then state.known[id]=nil end end
 compact(state.names)
 for id,text in pairs(state.nameKnown) do if not alive(text) then state.nameKnown[id]=nil end end
end
-- Registered page count and front-page identity are cheap UI lifecycle signals.
-- Unsupported clients retain compatibility discovery rather than trusting a timer.
local function watchPages()
 if state.watchUnavailable then return false,false end
 local manager=rawget(_G,'C_UIMgr')
 if type(manager)~='table'or type(manager.GetAllPagesCount)~='function'or type(manager.GetShowedTopPage)~='function'then return false,false end
 if not state.watchGroups then
  local ok,groups=pcall(function()
   local values=CS.System.Enum.GetValues(typeof(CS.Azur.Gameplay.EUIGroup))
   assert(values.Length>0 and values.Length<=16,'Unsupported UI group count')
   local rows={};for i=0,values.Length-1 do rows[#rows+1]={group=values:GetValue(i)}end;return rows
  end)
  state.watchGroups=ok and groups or{{}}
 end
 local ok,changed=pcall(function()
  local changed=false
  for _,watch in ipairs(state.watchGroups)do
   local count,front
   if watch.group~=nil then count=manager.GetAllPagesCount(watch.group);front=manager.GetShowedTopPage(watch.group)
   else count=manager.GetAllPagesCount();front=manager.GetShowedTopPage()end
   assert(type(count)=='number','Unsupported page count result')
   if type(front)=='string'then front=manager.GetPage(front)end
   local id,name,transform='','',nil
   if front then local go=front.gameObject;id,name,transform=go:GetInstanceID(),go.name,go.transform end
   local different=count~=watch.count or id~=watch.frontId;changed=changed or different
   watch.count=count;watch.frontId=id
   if different then watch.sensitive=type(name)=='string'and(name:lower():find('photo',1,true)or name:lower():find('player',1,true));watch.hierarchy=nil end
   if transform and watch.sensitive then
    local hierarchy=transform.hierarchyCount
    if hierarchy~=watch.hierarchy then watch.hierarchy=hierarchy;state.frontDirty=state.frontDirty or{};state.frontDirty[#state.frontDirty+1]=transform end
   end
  end
  return changed
 end)
 if not ok then state.watchUnavailable=true;state.watchError=tostring(changed);return false,false end
 return true,changed
end
local function refresh(force)
 if state.disposed or state.error then return end
 local start=U.Time.realtimeSinceStartupAsDouble
 local ok,err=pcall(function()
  if state.mode=='original'and not state.name then return end
  local watched,changed=watchPages();state.discoveryMode=watched and'page-events'or'compatibility'
  local urgent=force or state.depth>0
  if urgent or changed or not watched or start>=state.nextBind then
   if state.bindPages then state.bindPages()end;state.nextBind=start+.5
  end
  if urgent or changed or not watched or state.dirty or start>=state.nextDiscovery then
   state.scan(urgent or state.dirty);state.nextDiscovery=start+.5
  end
  if state.frontDirty then for _,root in ipairs(state.frontDirty)do inspect(root);state.scans=state.scans+1 end;state.frontDirty=nil end
  if state.name then nameGuard.apply(state.names,'custom',state.name)end
  if state.mode~='original'then guard.apply(state.targets,state.mode,state.value)end
 end)
 local duration=(U.Time.realtimeSinceStartupAsDouble-start)*1000
 state.calls=state.calls+1;state.totalMs=state.totalMs+duration;state.maxMs=math.max(state.maxMs,duration)
 if not ok then state.error=tostring(err);pcall(guard.restore);pcall(nameGuard.restore) end
end
function state.configure(mode,value,name)
 api.validate(mode,value);validateName(name and 'custom' or 'original',name or '')
 if mode~=state.mode then guard.restore()end
 if name~=state.name then nameGuard.restore()end
 state.mode=mode;state.value=value;state.name=name
 refresh();assert(not state.error,state.error)
end
-- Synchronous render events cover newly created photo canvases before batching.
state.before=function()refresh(false)end;state.after=function()refresh(false)end
U.Canvas.preWillRenderCanvases('+',state.before)
local ok,err=pcall(function()U.Canvas.willRenderCanvases('+',state.after)end)
if not ok then U.Canvas.preWillRenderCanvases('-',state.before);error(err)end
state.hooks={}
state.hookIndex={}
local function wrap(owner,name,before,after)
 local index=state.hookIndex[owner];if not index then index={};state.hookIndex[owner]=index end
 if index[name]then return end
 local original=owner[name]
 local rawOriginal=rawget(owner,name)
 if type(original)=='function' then
  local wrapped=function(...)
   local outer=state.depth==0;state.depth=state.depth+1
   if before and outer then refresh(true)end
   local result=table.pack(pcall(original,...))
   if after and outer then refresh(true)end
   state.depth=state.depth-1
   if not result[1]then error(result[2],0)end
   return table.unpack(result,2,result.n)
  end
  rawset(owner,name,wrapped);state.hooks[#state.hooks+1]={owner=owner,name=name,original=rawOriginal,wrapped=wrapped}
  index[name]=true
 end
end
local loadedPageSpecs={
 {'ui.pages.playerCard.pagePlayerCard','preOpen','initInfo','show'},
 {'ui.pages.chat.pagePlayerDetailInfo','preOpen','refreshPageView'},
 {'ui.pages.photo.pagePhotoPreview','initPlayerInfo','copyRoot','initCaptureCanvas','preOpen','show'},
}
local function bindLoadedOwners()
 local manager=rawget(_G,'C_UIMgr')
 if type(manager)=='table'then for _,name in ipairs({'Open','OpenRoot','OpenCutin'})do wrap(manager,name,true,true)end end
 if type(L_UI)=='table'then for _,name in ipairs({'open','openRoot','openPage'})do wrap(L_UI,name,true,true)end end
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
