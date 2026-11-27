import pathlib,subprocess,time
import os
loader=pathlib.Path(os.environ["AZURLUA_LOADER_ROOT"]).resolve()
p=pathlib.Path(__file__).resolve().parents[1]
root=p/'build'/('uid-render-tests-'+str(time.time_ns()))
(root/'runtime').mkdir(parents=True);(root/'mods/probe').mkdir(parents=True)
(root/'runtime/bootstrap.lua').write_bytes((loader/'runtime/bootstrap.lua').read_bytes())
guard=(p/'mod/guard.lua').read_text(encoding='utf8').split('[==[',1)[1].rsplit(']==]',1)[0]
render=(p/'mod/render.lua').read_text(encoding='utf8').split('[==[',1)[1].rsplit(']==]',1)[0]
(root/'mods/probe/install.lua').write_text('local api=(function()\n'+guard+'\nend)()\n'+render,encoding='utf8')
(root/'mods/probe/mod.ini').write_text('[mod]\napi=azlua1\nid=probe\nname=UID first render regression\nentry=main.lua\nenabled=true\n',encoding='utf8')
(root/'mods/probe/main.lua').write_text('''
return {on_start=function(ctx)
 local nextId=0
 local function object(t)nextId=nextId+1;t.id=nextId;t.GetInstanceID=function(self)return self.id end;return t end
 local function text(name,value,kind)return object{name=name,text=value,enabled=true,kind=kind or 'TMP'}end
 local function array(items)local a={Length=#items};for i,o in ipairs(items)do a[i-1]=o end;return a end
 local roots={}
 local function canvas(texts)
  local root=object{isActiveAndEnabled=true,gameObject={scene={IsValid=function()return true end}}};root.rootCanvas=root;root.transform={GetComponentsInChildren=function(_,typ,all)
   assert(all,'Inactive UI labels must be included');local result={};for _,t in ipairs(texts)do if t.kind==typ then result[#result+1]=t end end;return array(result)
  end};roots[#roots+1]=root;return root
 end
 local before,after={},{}
 local function event(callbacks)
  return function(action,f)if action=='+' then callbacks[f]=true else assert(callbacks[f],'Wrong render callback removed');callbacks[f]=nil end end
 end
 local hud=text('txt_uid','UID:314159');canvas({hud})
 local captures=0;local originalCapture=function(a,b)captures=captures+1;assert(not hud.enabled,'Capture started before applying UID mode');return a,b end
 local photo={capture=originalCapture,captureUI=originalCapture}
 _G.CS={UnityEngine={Object={op_Implicit=function(o)return not o.dead end},UI={Text='Text'},Resources={FindObjectsOfTypeAll=function()return array(roots)end},Canvas={preWillRenderCanvases=event(before),willRenderCanvases=event(after)},Time={realtimeSinceStartupAsDouble=1}},TMPro={TMP_Text='TMP'}}
 _G.typeof=function(x)return x end
 _G.L_CommonUtil={isValid=function(o)return o~=nil and not o.dead end}
 _G.package={loaded={['ui.manager.photo.photoManager']=photo}}
 setmetatable(_G,{__newindex=function(t,k,v)if k~='__AZURLUA_UID_DISPLAY' then rawset(t,k,v)end end})
 assert(require('install'));local state=assert(_G.__AZURLUA_UID_DISPLAY,'Strict game global environment lost render state')
 state.configure('hide','123');assert(not hud.enabled)
 local profile=text('txt_playerId','314159');local petGuid=text('txt_petGuid','1234')
 local nickname=text('txt_name','Actual Player');nickname.transform={parent={name='header',parent={name='pagePlayerCard'}}}
 local petName=text('txt_name','Pet Name');petName.transform={parent={name='list_pets',parent={name='pagePlayerCard'}}}
 canvas({profile,petGuid,nickname,petName})
 for f in pairs(before)do f()end
 assert(not profile.enabled and petGuid.enabled,'Fresh personal-info canvas leaked UID or changed a GUID')
 state.configure('custom','000007','星原旅人');assert(hud.text=='UID:000007' and profile.text=='000007' and profile.enabled)
 assert(nickname.text=='星原旅人' and petName.text=='Pet Name','Player name did not apply or changed pet names')
 local stamp=text('watermark','UID： 314159','Text');canvas({stamp})
 for f in pairs(after)do f()end
 assert(stamp.text=='UID： 000007','New legacy photo-capture canvas missed same-frame UID replacement')
 local latePhoto=text('txt_playerLevel','');latePhoto.transform={parent={name='playerInfo',parent={name='extraDisplay'}}};canvas({latePhoto})
 for f in pairs(before)do f()end
 latePhoto.text='UID:314159';for f in pairs(after)do f()end
 assert(latePhoto.text=='UID:000007','Photo UID under misleading player-level name leaked after late binding')
 profile.text='314159';for f in pairs(before)do f()end;assert(profile.text=='000007','Refresh overwrite leaked UID')
 local latePage={preOpen=function()profile.text='314159';return 'late-page-result'end};package.loaded['ui.pages.photo.pagePhotoPreview']=latePage
 for f in pairs(before)do f()end;assert(latePage.preOpen()=='late-page-result'and profile.text=='000007','Naturally loaded page missed UID guard after removing forced preloads')
 state.configure('hide','123');assert(nickname.text=='Actual Player','Disabling custom name did not restore original');local a,b=photo.capture('a','b');assert(a=='a' and b=='b' and captures==1,'Capture return values changed')
 local thirdParty=function()end;photo.captureUI=thirdParty
 state.dispose();assert(next(before)==nil and next(after)==nil and _G.__AZURLUA_UID_DISPLAY==nil,'Callbacks were not removed')
 assert(hud.enabled and hud.text=='UID:314159' and profile.enabled and profile.text=='314159' and stamp.text=='UID： 314159','Stop failed to restore UI')
 assert(photo.capture==originalCapture and photo.captureUI==thirdParty,'Capture hook ownership restoration failed')
 setmetatable(_G,nil)
 ctx.write_state('proof.txt','PASS fresh profile canvas before first draw, photo canvas outside UI root, legacy text, raw digits/format, refreshed UID, capture ordering/returns, callback removal and hook ownership')
end}
''',encoding='utf8')
r=subprocess.run([str(loader/'build/VMFixture.exe'),str(root)],capture_output=True,timeout=8)
assert r.returncode==0,(r.stdout,r.stderr)
assert (root/'state/probe/proof.txt').exists(),(root/'status.json').read_text(encoding='utf8')
print((root/'state/probe/proof.txt').read_text(encoding='utf8'));print('UID render evidence:',root)
