# -*- coding: utf-8 -*-
"""R90 检索词逐词单测：禁用 OR 组合，逐词记录命中数。
usage: python _r90_probe.py repo   -> 仓库检索逐词
       python _r90_probe.py code   -> 代码检索逐词(需 PAT)
"""
import json, sys, time, os, urllib.request, urllib.parse, urllib.error

TOK = ""
p = r"C:\Library\_tools\.gh_token"
if os.path.exists(p):
    TOK = open(p, encoding="utf-8").read().strip()

UA = {"User-Agent": "daoli-oss-hunter-r90/1.0", "Accept": "application/vnd.github+json"}


def get(url, auth=False):
    h = dict(UA)
    if auth and TOK:
        h["Authorization"] = "Bearer " + TOK
    for k in range(3):
        try:
            req = urllib.request.Request(url, headers=h)
            with urllib.request.urlopen(req, timeout=25) as r:
                return json.loads(r.read().decode("utf-8", "replace")), 200
        except urllib.error.HTTPError as e:
            if e.code in (403, 429):
                time.sleep(22)
                continue
            return {"_err": e.code, "_body": e.read().decode("utf-8", "replace")[:200]}, e.code
        except Exception as e:
            time.sleep(2)
            return {"_err": str(e)}, -1
    return {"_err": "ratelimit-retry-exhausted"}, 403


WORDS = ["permeate", "reverse osmosis", "headbox", "paper machine", "float glass",
         "tin bath", "electrode coating", "calendering", "ultrafiltration",
         "dewatering", "TcPOU"]

mode = sys.argv[1] if len(sys.argv) > 1 else "repo"
res = {}
if mode == "repo":
    for w in WORDS:
        q = "%s+(structured+text+OR+plc)" % urllib.parse.quote_plus(w)
        # 逐词单测：主词 alone
        url = "https://api.github.com/search/repositories?q=%s&per_page=5" % urllib.parse.quote_plus(w)
        d, code = get(url)
        n = d.get("total_count", -1) if isinstance(d, dict) else -1
        hits = [it["full_name"] for it in (d.get("items") or [])] if code == 200 else []
        res[w] = {"q": w, "total": n, "http": code, "top": hits[:3]}
        print("%-22s total=%-6s http=%s top=%s" % (w, n, code, hits[:2]))
        time.sleep(7)
else:
    # 代码检索：阴性对照链路验证
    tests = ["extension:TcPOU",
             "extension:TcPOU PID",
             "extension:TcPOU permeate",
             "extension:TcPOU headbox",
             "extension:TcPOU float glass",
             "extension:TcPOU calendering",
             "extension:st PID",
             "extension:scl PID"]
    for t in tests:
        url = "https://api.github.com/search/code?q=%s&per_page=3" % urllib.parse.quote_plus(t)
        d, code = get(url, auth=True)
        n = d.get("total_count", -1) if isinstance(d, dict) else -1
        items = [it.get("repository", {}).get("full_name") + "/" + it.get("path", "")
                 for it in (d.get("items") or [])] if code == 200 else []
        res[t] = {"total": n, "http": code, "items": items[:3],
                  "err": d.get("_body") if code != 200 else None}
        print("%-34s total=%-6s http=%-4s %s" % (t, n, code, items[:2] if items else (d.get("_body", "")[:120])))
        time.sleep(7)

out = r"C:\Library\_Staging_Raw\_r90_probe_%s.json" % mode
json.dump(res, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("saved", out)
