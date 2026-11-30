local frame,metrics,canvases,front,pageCount,before,after,state,uid,photo,allTexts,nickname
local mod={}
local function array(list)local a={Length=#list};for i,v in ipairs(list)do a[i-1]=v end;return a end
local function draw()for f in pairs(before)do f()end;for f in pairs(after)do f()end end
local nextId=0
local function object(row)nextId=nextId+1;row.id=nextId;row.GetInstanceID=function(self)return self.id end;return row end
local function text(name,value,kind)
 local row=object{name=name,enabled=true,kind=kind or'TMP',value=value}
 return setmetatable(row,{__index=function(t,k)if k=='text'then metrics.textReads=metrics.textReads+1;return t.value end end,__newindex=function(t,k,v)if k=='text'then metrics.textWrites=metrics.textWrites+1;t.value=v else rawset(t,k,v)end end})
end
local function canvas(texts,name)
 local transform={hierarchyCount=1000}
 function transform:GetComponentsInChildren(kind)
  metrics.walks=metrics.walks+1;local found={}
  for _,item in ipairs(texts)do if item.kind==kind then found[#found+1]=item end end
  return array(found)
 end
 local go=object{name=name or'pageMainCity',transform=transform,scene={IsValid=function()return true end}}
 local root=object{isActiveAndEnabled=true,gameObject=go,transform=transform};root.rootCanvas=root
 canvases[#canvases+1]=root;return root,{gameObject=go}
end
local function resetMetrics()metrics={finds=0,walks=0,textReads=0,textWrites=0}end
function mod.on_start(ctx)
 frame=0;resetMetrics();canvases={};pageCount=1;before={};after={}
 local texts={};allTexts=texts;for i=1,1000 do texts[#texts+1]=text('txt_label'..i,'Ordinary text '..i)end
 uid=text('txt_uid','UID:314159');texts[#texts+1]=uid
 nickname=text('txt_name','Actual Player');nickname.transform={parent={name='bg',parent={name='module_base_info',parent={name='pagePlayerCard'}}}};texts[#texts+1]=nickname
 local root;root,front=canvas(texts)
 for i=1,116 do canvases[#canvases+1]=object{isActiveAndEnabled=true,gameObject=root.gameObject,rootCanvas=root,transform=root.transform}end
 local function event(list)return function(op,f)if op=='+'then list[f]=true else assert(list[f]);list[f]=nil end end end
 _G.CS={UnityEngine={Canvas={preWillRenderCanvases=event(before),willRenderCanvases=event(after)},Time={realtimeSinceStartupAsDouble=1},UI={Text='Text'},Resources={FindObjectsOfTypeAll=function()metrics.finds=metrics.finds+1;return array(canvases)end}},TMPro={TMP_Text='TMP'}}
 CS.Azur={Gameplay={EUIGroup='UIGroup'}};CS.System={Enum={GetValues=function(typ)assert(typ=='UIGroup');return{Length=2,GetValue=function(_,i)return i end}end}}
 _G.typeof=function(v)return v end;_G.L_CommonUtil={isValid=function(o)return o~=nil and not o.dead end}
 _G.C_UIMgr={GetAllPagesCount=function(group)assert(group==0 or group==1,'Missing UI group');return group==0 and pageCount or 0 end,GetShowedTopPage=function(group)assert(group==0 or group==1,'Missing UI group');if group==0 then return front end end,Open=function()end}
 photo={}
 function photo.capture()
  local stamp=text('txt_playerId','314159');canvas({stamp},'captureRoot')
  draw();return not stamp.enabled,nil,'saved'
 end
 function photo.captureUI()error('expected photo failure')end
 _G.package={loaded={['ui.manager.photo.photoManager']=photo}}
 assert(require('install'));state=assert(_G.__AZURLUA_UID_DISPLAY);state.configure('hide','123','Test Player')
 resetMetrics()
end
function mod.on_tick(ctx)
 if frame>=180 then return end
 -- Spread the simulation across native ticks so no test callback exceeds the budget.
 for i=1,6 do
  frame=frame+1;CS.UnityEngine.Time.realtimeSinceStartupAsDouble=1+frame/90
  canvases[1].transform.hierarchyCount=1000+frame%2
  draw()
 end
 if frame==180 then
  local row={frames=frame,resources=metrics.finds,textWalks=metrics.walks,textReads=metrics.textReads}
  CS.UnityEngine.Time.realtimeSinceStartupAsDouble=10;state.configure('hide','123','Test Player')
  CS.UnityEngine.Time.realtimeSinceStartupAsDouble=10.01
  local profile=text('txt_playerId','314159');allTexts[#allTexts+1]=profile;local added,page=canvas({profile},'pagePlayerCard');added.rootCanvas=canvases[1];front=page;pageCount=pageCount+1
  draw();row.newPageProtected=not profile.enabled
  uid.enabled=true;draw();row.nativeOverwriteProtected=not uid.enabled
  nickname.text='Native Player';draw();row.nameOverwriteProtected=nickname.text=='Test Player'
  local protected,hole,last=photo.capture();row.captureProtected=protected;assert(hole==nil and last=='saved','Capture return values changed')
  assert(not pcall(photo.captureUI),'Photo error was swallowed');row.depthRestored=state.depth==nil or state.depth==0
  state.dispose();assert(next(before)==nil and next(after)==nil,'Callbacks leaked')
  if state.discoveryMode then
   local attempts=0;C_UIMgr.GetAllPagesCount=function()attempts=attempts+1;error('Unsupported native page API')end
   assert(require('install_again'));local fallback=assert(__AZURLUA_UID_DISPLAY);fallback.configure('hide','123')
   draw();draw();assert(attempts==1 and fallback.discoveryMode=='compatibility','Failing native APIs retried on every render')
   fallback.dispose();assert(next(before)==nil and next(after)==nil)
  end
  ctx.write_state('metrics.json',string.format('{"frames":%d,"resources":%d,"textWalks":%d,"textReads":%d,"newPageProtected":%s,"nativeOverwriteProtected":%s,"nameOverwriteProtected":%s,"captureProtected":%s,"depthRestored":%s}',row.frames,row.resources,row.textWalks,row.textReads,tostring(row.newPageProtected),tostring(row.nativeOverwriteProtected),tostring(row.nameOverwriteProtected),tostring(row.captureProtected),tostring(row.depthRestored)))
 end
end
return mod
