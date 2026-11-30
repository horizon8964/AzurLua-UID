from pathlib import Path
import json,shutil,subprocess,time
import os
p=Path(__file__).resolve().parents[1];loader=Path(os.environ['AZURLUA_LOADER_ROOT']).resolve();root=p/'build'/('uid-main-perf-'+str(time.time_ns()));d=root/'mods/probe';d.mkdir(parents=True);(root/'runtime').mkdir()
shutil.copy2(loader/'runtime/bootstrap.lua',root/'runtime/bootstrap.lua');shutil.copy2(p/'tests/uid_main_performance_fixture.lua',d/'main.lua');shutil.copy2(p/'mod/main.lua',d/'production.lua')
(d/'mod.ini').write_text('[mod]\napi=azlua1\nid=probe\nentry=main.lua\nenabled=true\n',encoding='utf-8')
(d/'render.lua').write_text("return 'INSTALL'",encoding='utf-8')
(d/'bridge.lua').write_text("local a={starts=0,installs=0,configures=0,stops=0};function a.environment()a.starts=a.starts+1;return{}end;function a.execute(_,env,source)if source=='INSTALL'then a.installs=a.installs+1 elseif source:find('.configure',1,true)then a.configures=a.configures+1 elseif source:find('dispose',1,true)then a.stops=a.stops+1 end;return{1,'page-events'}end;return a",encoding='utf-8')
r=subprocess.run([str(loader/'build/VMFixture.exe'),str(root)],capture_output=True,timeout=10);status=json.loads((root/'status.json').read_text(encoding='utf-8'));assert r.returncode==0 and status['mods'][0]['state']=='running',status
print((root/'state/probe/proof.txt').read_text(encoding='utf-8'));print('Evidence:',root)
