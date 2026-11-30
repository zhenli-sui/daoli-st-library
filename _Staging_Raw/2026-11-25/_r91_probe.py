# -*- coding: utf-8 -*-
"""R91 四族逐词单测探针：repo search，不组合 OR，逐词独立记录 total_count。"""
import json, time, urllib.request, urllib.parse, urllib.error, os, sys

UA = {"User-Agent": "daoli-oss-hunter/1.0"}
OUT = r"C:\Library\_Staging_Raw\2026-11-25\_r91_family.json"

FAM = {
 "A_cement": ["grate cooler", "clinker cooler", "preheater", "rotary kiln"],
 "B_lyophil": ["freeze dry", "lyophiliz", "sublimation", "vacuum drying"],
 "C_tire": ["vulcaniz", "curing press", "tyre", "tire"],
 "D_dyeing": ["jigger", "overflow dyeing", "merceriz", "bleaching"],
}

def api(url, tries=3):
    for _ in range(tries):
        try:
            r = urllib.request.Request(url, headers=UA)
            with urllib.request.urlopen(r, timeout=25) as resp:
                return json.loads(resp.read().decode("utf-8", "replace"))
        except urllib.error.HTTPError as e:
            if e.code in (403, 429):
                print("   limit, sleep 25", flush=True); time.sleep(25); continue
            print("   HTTP", e.code, flush=True); return {"__err": e.code}
        except Exception as e:
            print("   ERR", e, flush=True); time.sleep(4)
    return {"__err": "fail"}

res = {}
for fam, words in FAM.items():
    res[fam] = {}
    for w in words:
        q = w + " in:name,description,readme"
        url = ("https://api.github.com/search/repositories?q=%s&sort=stars&order=desc&per_page=5"
               % urllib.parse.quote(q))
        d = api(url)
        if "__err" in d:
            res[fam][w] = {"error": d["__err"]}
            print("%-18s %-16s ERROR %s" % (fam, w, d["__err"]), flush=True)
            continue
        items = d.get("items", [])
        res[fam][w] = {"total": d.get("total_count", 0),
                       "top": [{"full": it["full_name"], "stars": it["stargazers_count"],
                                "spdx": (it.get("license") or {}).get("spdx_id"),
                                "desc": (it.get("description") or "")[:120],
                                "size": it.get("size")} for it in items]}
        print("%-18s %-16s total=%-8d top=%s" % (fam, w, d.get("total_count", 0),
              ", ".join("%s(%s)" % (it["full_name"], (it.get("license") or {}).get("spdx_id")) for it in items[:3])), flush=True)
        time.sleep(7)

json.dump(res, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("saved", OUT)
