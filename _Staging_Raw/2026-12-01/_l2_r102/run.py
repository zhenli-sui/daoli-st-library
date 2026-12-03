import io,os,json,subprocess,time,sys
p=r"C:\Library\_Staging_Raw\2026-12-01\_r102_files.txt"
files=[l.strip() for l in io.open(p,encoding="utf-8") if l.strip()]
out=r"C:\Library\_Staging_Raw\2026-12-01\_l2_r102"
res=[];t_all=time.time()
for i,f in enumerate(files,1):
    j=os.path.join(out,"r%02d.json"%i)
    t=time.time()
    pr=subprocess.run(["python",r"C:\Library\_tools\l2_check.py","--no-cache","--out",j,f],
                      capture_output=True,text=True,encoding="utf-8",errors="ignore",timeout=300)
    el=time.time()-t
    d={}
    try: d=json.load(io.open(j,encoding="utf-8"))
    except Exception: pass
    r0=(d.get("results") or [{}])[0]
    res.append({"idx":i,"name":os.path.basename(f),"file":f,"rc":pr.returncode,"elapsed":round(el,2),
                "l2_rc":r0.get("rc"),"pass":r0.get("pass"),"first_error":r0.get("first_error",""),
                "verified":r0.get("verified",True),"note":r0.get("note",""),
                "dep_rounds":r0.get("dep_rounds"),"dep_count":r0.get("dep_count"),
                "stdout":pr.stdout[-400:]})
    print("%02d %-44s rc=%s pass=%s %.2fs %s"%(i,os.path.basename(f),pr.returncode,r0.get("pass"),el,(r0.get("first_error") or "")[:60]),flush=True)
json.dump({"round":"R102","jobs":1,"no_cache":True,"total":len(res),"elapsed_total":round(time.time()-t_all,1),"results":res},
          io.open(os.path.join(out,"_l2_all.json"),"w",encoding="utf-8"),ensure_ascii=False,indent=1)
print("L2 总耗时 %.1fs 平均 %.2fs/件"%(time.time()-t_all,(time.time()-t_all)/len(res)))
