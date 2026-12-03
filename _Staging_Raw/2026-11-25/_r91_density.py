# -*- coding: utf-8 -*-
"""R91: 找 ST 密度高的未采绿区仓 —— 搜索 + 树内 ST 文件计数。"""
import json, time, urllib.request, urllib.parse, urllib.error

UA = {"User-Agent": "daoli-oss-hunter/1.0"}
QUERIES = ["TwinCAT3 library in:name,description",
           "CODESYS library in:name,description",
           "PLCopen in:name,description",
           "simatic ax in:name,description",
           "IEC61131 library in:name,description"]
EXT = (".st", ".scl", ".tcpou", ".tcdut", ".exp", ".iecst")

def api(u, tries=3):
    for _ in range(tries):
        try:
            r = urllib.request.Request(u, headers=UA)
            with urllib.request.urlopen(r, timeout=25) as resp:
                return json.loads(resp.read().decode("utf-8", "replace"))
        except urllib.error.HTTPError as e:
            if e.code in (403, 429):
                print("  limit sleep 25", flush=True); time.sleep(25); continue
            return {"__err": e.code}
        except Exception as e:
            print("  ERR", e, flush=True); time.sleep(3)
    return {"__err": "fail"}

cands = {}
for q in QUERIES:
    d = api("https://api.github.com/search/repositories?q=%s&sort=stars&order=desc&per_page=12"
            % urllib.parse.quote(q))
    if "__err" in d:
        print("Q ERR", q, d["__err"], flush=True); continue
    print("Q %-40s total=%d" % (q, d.get("total_count", 0)), flush=True)
    for it in d.get("items", []):
        spdx = (it.get("license") or {}).get("spdx_id")
        cands[it["full_name"]] = {"spdx": spdx, "stars": it["stargazers_count"],
                                  "desc": (it.get("description") or "")[:100],
                                  "branch": it.get("default_branch")}
    time.sleep(7)

print("candidates:", len(cands), flush=True)
out = []
for full, m in cands.items():
    if m["spdx"] in ("GPL-3.0", "AGPL-3.0", "GPL-2.0"):
        continue
    t = api("https://api.github.com/repos/%s/git/trees/%s?recursive=1" % (full, m["branch"]))
    if "__err" in t:
        continue
    files = [x["path"] for x in t.get("tree", []) if x.get("type") == "blob"
             and x["path"].lower().endswith(EXT)]
    m["st_files"] = len(files)
    m["sample"] = files[:3]
    out.append((full, m))
    print("%-52s %-12s st=%-4d %s" % (full, m["spdx"], len(files), m["sample"][:2]), flush=True)
    time.sleep(1)

json.dump({k: v for k, v in out}, open(r"C:\Library\_Staging_Raw\2026-11-25\_r91_density.json", "w",
          encoding="utf-8"), ensure_ascii=False, indent=1)
print("--- top by st_files ---")
for full, m in sorted(out, key=lambda x: -x[1]["st_files"])[:10]:
    print("%-52s %-12s st=%-4d stars=%-5d %s" % (full, m["spdx"], m["st_files"], m["stars"], m["desc"][:70]))
