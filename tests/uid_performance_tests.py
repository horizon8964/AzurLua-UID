from pathlib import Path
import json,shutil,subprocess,time,argparse
import os
p=Path(__file__).resolve().parents[1];loader=Path(os.environ['AZURLUA_LOADER_ROOT']).resolve();root=p/'build'/('uid-perf-tests-'+str(time.time_ns()))
a=argparse.ArgumentParser();a.add_argument('--baseline',type=Path);a.add_argument('--provided',type=Path);args=a.parse_args()
variants={}
if args.baseline:variants['0.2.1']=args.baseline
if args.provided:variants['0.2.3']=args.provided
variants['0.2.4']=p/'mod'
results={}
for version,folder in variants.items():
 case=root/version;d=case/'mods/probe';d.mkdir(parents=True);(case/'runtime').mkdir();shutil.copy2(loader/'runtime/bootstrap.lua',case/'runtime/bootstrap.lua')
 shutil.copy2(p/'tests/uid_performance_fixture.lua',d/'main.lua')
 (d/'mod.ini').write_text('[mod]\napi=azlua1\nid=probe\nentry=main.lua\nenabled=true\n',encoding='utf-8')
 source=lambda name:(folder/name).read_text(encoding='utf-8-sig').split('[==[',1)[1].rsplit(']==]',1)[0]
 installed='local api=(function()\n'+source('guard.lua')+'\nend)()\n'+source('render.lua')
 for name in ['install.lua','install_again.lua']:(d/name).write_text(installed,encoding='utf-8')
 run=subprocess.run([str(loader/'build/VMFixture.exe'),str(case),'--long-run'],capture_output=True,timeout=15)
 status=json.loads((case/'status.json').read_text(encoding='utf-8'));proof=case/'state/probe/metrics.json';assert run.returncode==0 and proof.exists(),status
 results[version]=json.loads(proof.read_text(encoding='utf-8'));print(version,json.dumps(results[version],ensure_ascii=False))
new=results['0.2.4']
if '0.2.1'in results:assert results['0.2.1']['resources']>=360 and results['0.2.1']['textWalks']>=360
assert new['resources']<=5 and new['textWalks']==0 and new['textReads']<=360,new
assert all(new[k]for k in ['newPageProtected','nativeOverwriteProtected','nameOverwriteProtected','captureProtected','depthRestored']),new
if '0.2.3'in results:assert not all(results['0.2.3'][k]for k in ['newPageProtected','nativeOverwriteProtected','captureProtected']),results['0.2.3']
(root/'comparison.json').write_text(json.dumps(results,ensure_ascii=False,indent=2),encoding='utf-8')
print('PASS steady-state discovery/text-walk budgets, frame-time ownership checks and page/capture protection'+('; 0.2.3 regression reproduced'if '0.2.3'in results else''))
print('Evidence:',root)
