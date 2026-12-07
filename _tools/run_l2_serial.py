import subprocess, sys, json, os, time
files=[l.strip() for l in open(sys.argv[1],encoding='utf-8') if l.strip()]
out={}
t0=time.time()
for i,f in enumerate(files,1):
    r=subprocess.run([sys.executable,'C:/Library/_tools/l2_check.py',f,'--no-cache','--json'],
                     capture_output=True,text=True,timeout=180)
    ok=False; errs=[]
    try:
        d=json.loads(r.stdout.strip().split('\n')[-1])
        ok = d.get('status')=='PASS' or d.get('result')=='PASS' or d.get('pass') is True
        errs=d.get('errors') or d.get('codes') or []
    except Exception:
        ok = r.returncode==0
        errs=[r.stdout[-200:]] if r.returncode!=0 else []
    out[os.path.basename(f)]={'pass':bool(ok),'rc':r.returncode,'errs':errs}
    print(f'[{i}/{len(files)}] {"PASS" if ok else "FAIL"} {os.path.basename(f)} {round(time.time()-t0,1)}s',flush=True)
json.dump(out,open(sys.argv[2],'w',encoding='utf-8'),ensure_ascii=False,indent=1)
p=sum(1 for v in out.values() if v['pass'])
print(f'=== TOTAL {len(files)} PASS {p} FAIL {len(files)-p} in {round(time.time()-t0,1)}s ===')
