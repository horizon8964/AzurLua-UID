import pathlib, subprocess, time
import os
loader=pathlib.Path(os.environ['AZURLUA_LOADER_ROOT']).resolve()
project=pathlib.Path(__file__).resolve().parents[1]
root=project/'build'/('uid-tests-'+str(time.time_ns()))
(root/'runtime').mkdir(parents=True);(root/'mods/probe').mkdir(parents=True)
(root/'runtime/bootstrap.lua').write_bytes((loader/'runtime/bootstrap.lua').read_bytes())
source=(project/'mod/guard.lua').read_text(encoding='utf8')
assert source.startswith('return [==[\n') and source.rstrip().endswith(']==]')
(root/'mods/probe/guard.lua').write_text(source.split('[==[',1)[1].rsplit(']==]',1)[0],encoding='utf8')
(root/'mods/probe/mod.ini').write_text('[mod]\napi=azlua1\nid=probe\nname=UID regression\nentry=main.lua\nenabled=true\n',encoding='utf8')
(root/'mods/probe/main.lua').write_text('''
local api=require('guard')
return {on_start=function(ctx)
 local function text(id,value,enabled)return {id=id,text=value,enabled=enabled}end
 local g=api.new(function(o,k)return o[k]end,function(o,k,v)o[k]=v end,function(o)return not o.dead end,function(o)return o.id end)
 local a=text(1,'UID:314159',true);local b=text(2,'UID:314159',false)
 g.apply({a,b},'hide','');assert(not a.enabled and not b.enabled and a.text=='UID:314159')
 g.apply({a,b},'custom','000123');assert(a.enabled and not b.enabled and a.text=='UID:000123')
 a.text='UID:271828';g.apply({a,b},'custom','456');assert(a.text=='UID:456')
 g.apply({a,b},'original','');assert(a.text=='UID:271828' and b.text=='UID:314159' and a.enabled and not b.enabled)
 g.apply({a,b},'custom','789');a.text='external';g.restore();assert(a.text=='external' and b.text=='UID:314159')
 g.apply({a},'hide','');a.dead=true;local replacement=text(1,'UID:new',true);g.apply({replacement},'custom','99');g.restore();assert(replacement.text=='UID:new' and replacement.enabled)
 g.restore()
 local profile=text(8,'314159',true);local photo=text(9,'UID: 314159',true);local rich=text(10,'<color=#123456>UID：314159</color>',true)
 g.apply({profile,photo,rich},'custom','0000123');assert(profile.text=='0000123' and photo.text=='UID: 0000123' and rich.text=='<color=#123456>UID：0000123</color>')
 g.apply({profile,photo,rich},'hide','');assert(profile.text=='314159' and not profile.enabled);g.restore();assert(profile.text=='314159' and profile.enabled)
 for _,v in ipairs({'','1<color=red>','12 34','123456789012345678901','１２３'})do assert(not pcall(api.validate,'custom',v),'Unsafe custom UID accepted')end
 assert(not pcall(api.validate,'invalid','123'));assert(api.validate('custom','000123')=='custom')
 local formats,unusedReads=0,0
 local cached=api.new(function(o,k)if k=='enabled'then unusedReads=unusedReads+1 end;return o[k]end,function(o,k,v)o[k]=v end,function()return true end,function(o)return o.id end,function(original,value)formats=formats+1;return api.format(original,value)end)
 local stable=text(99,'UID:1234',true);local list={stable}
 for i=1,600 do cached.apply(list,'custom','0009')end
 assert(formats==1 and unusedReads==0,'Steady custom mode reformatted unchanged text or read unused enabled property')
 stable.text='UID:555';cached.apply(list,'custom','0009');assert(formats==2 and stable.text=='UID:0009');cached.restore();assert(stable.text=='UID:555')
 ctx.write_state('proof.txt','PASS UID hide/custom/original, leading zeroes, latest originals, third-party ownership, inactive labels, destroyed and reused IDs, numeric validation')
end}
''',encoding='utf8')
result=subprocess.run([str(loader/'build/VMFixture.exe'),str(root)],capture_output=True,timeout=8)
assert result.returncode==0,(result.stdout,result.stderr)
assert (root/'state/probe/proof.txt').exists(),(root/'status.json').read_text(encoding='utf8')
print((root/'state/probe/proof.txt').read_text(encoding='utf8'));print('UID evidence:',root)
