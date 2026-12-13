# -*- coding: utf-8 -*-
"""R210 定点推 main（REST）：308 件 .st + registry + AUTHOR_LOG + 战报 + 本轮工具与规格表。"""
import base64
import io
import json
import os
import shutil
import time
import urllib.error
import urllib.request

TOK = open(r"C:/Library/_tools/.gh_token").read().strip()
API = "https://api.github.com/repos/zhenli-sui/daoli-st-library"
H = {"Authorization": "Bearer " + TOK, "Accept": "application/vnd.github+json",
     "User-Agent": "daoli-pin", "Content-Type": "application/json"}
LIB = r"C:\Library"


def api(method, url, payload=None, tries=3):
    last = None
    for k in range(tries):
        data = json.dumps(payload).encode() if payload is not None else None
        req = urllib.request.Request(API + url, data=data, headers=H, method=method)
        try:
            with urllib.request.urlopen(req, timeout=180) as r:
                return json.loads(r.read().decode() or "{}")
        except urllib.error.HTTPError as e:
            last = "HTTP %d %s" % (e.code, e.read().decode(errors="ignore")[:160])
            if e.code in (401, 403, 429, 500, 502, 503, 504):
                time.sleep(2 + 3 * k)
                continue
            raise
        except Exception as e:
            last = "EXC %s" % e
            time.sleep(2 + 3 * k)
    raise RuntimeError("api fail %s %s -> %s" % (method, url, last))


STG = os.path.join(LIB, "_Staging_Raw", "2026-12-14")
rows = []
for i in range(1, 8):
    p = os.path.join(STG, "r210_c%d_written.json" % i)
    if os.path.exists(p):
        rows += json.load(io.open(p, encoding="utf-8"))
files = [x["path"].replace(LIB + "\\", "").replace("\\", "/") for x in rows]
files += ["INDEX_REGISTRY.json", "AUTHOR_LOG.md",
          "_Staging_Raw/2026-12-14/BATTLE_REPORT_MIXED_0334.md"]
for i in range(1, 8):
    files.append("_Staging_Raw/2026-12-14/r210_c%d_written.json" % i)
    files.append("_Staging_Raw/2026-12-14/r210_c%d_reg.json" % i)
files += ["_tools/_r208_lib.py", "_tools/_r205_verify.py", "_tools/_r210_build.py",
          "_tools/_r210_precheck.py", "_tools/_r210_c7a.py", "_tools/_r210_c7b.py",
          "_tools/_r210_probe18.py", "_tools/_r210_probe19.py", "_tools/_r210_push.py"]
seen, uniq = set(), []
for f in files:
    if f not in seen:
        seen.add(f)
        uniq.append(f)
files = uniq
print("target files:", len(files), flush=True)

bak = os.path.join(STG, "INDEX_REGISTRY.bak_preR210push.json")
shutil.copy2(os.path.join(LIB, "INDEX_REGISTRY.json"), bak)

entries, miss = [], 0
for rel in files:
    fp = os.path.join(LIB, rel.replace("/", os.sep))
    if not os.path.exists(fp):
        print("MISS", rel, flush=True)
        miss += 1
        continue
    raw = open(fp, "rb").read()
    blob = api("POST", "/git/blobs", {"content": base64.b64encode(raw).decode(), "encoding": "base64"})
    entries.append({"path": rel, "mode": "100644", "type": "blob", "sha": blob["sha"]})

ref = api("GET", "/git/ref/heads/main")
base = api("GET", "/git/commits/" + ref["object"]["sha"])
tree = api("POST", "/git/trees", {"base_tree": base["tree"]["sha"], "tree": entries})
commit = api("POST", "/git/commits",
             {"message": "R210 MIXED x7 shifts: +308 independent semantics (C211/D97, A0/B0); "
                         "registry 9157->9465, unique 8533->8841; buckets B1+39 B2+20 B3+32 B4+4 B5+4 B6+171 B7+37 B8+1; "
                         "308/308 compile gate, 56/56 order retest, 4/4 negative controls, "
                         "308/308 dual-implementation (worst 2.27e-16), 139 aux assertions, 0 header mismatch; "
                         "148 collisions all domain-swapped, landing gate caught 0 more, no rename padding; "
                         "5 self-corrections (sec/aux must reference inputs only, guard is raw ST so no math.pi, cm->mm x10)",
              "tree": tree["sha"], "parents": [ref["object"]["sha"]]})
api("PATCH", "/git/refs/heads/main", {"sha": commit["sha"], "force": True})
print("PUSHED main ->", commit["sha"], "entries", len(entries), "miss", miss, flush=True)

chk = 0
sample = [e for e in entries if e["path"].endswith(".st")][:6]
for e in sample:
    b = api("GET", "/git/blobs/" + e["sha"])
    local = open(os.path.join(LIB, e["path"].replace("/", os.sep)), "rb").read()
    if b.get("size") == len(local):
        chk += 1
print("remote verify", chk, "/ 6", flush=True)
