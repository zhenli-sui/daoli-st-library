# -*- coding: utf-8 -*-
"""R214 定点推 main（REST）：300 件 .st + registry + AUTHOR_LOG + 战报 + 登记单 + 本轮工具与规格表。"""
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
STG = os.path.join(LIB, "_Staging_Raw", "2026-12-14")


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


TAGS = ["s1", "s2", "s3", "s4", "s5", "s6", "s10", "s11", "s12", "s13"]
rows = []
for nm in TAGS:
    p = os.path.join(STG, "r212_%s_written.json" % nm)
    if os.path.exists(p):
        rows += json.load(io.open(p, encoding="utf-8"))
    else:
        print("MISS written json", nm, flush=True)
seen, uniq_rows = set(), []
for x in rows:
    if x["name"] not in seen:
        seen.add(x["name"])
        uniq_rows.append(x)
rows = uniq_rows
files = [x["path"].replace(LIB + "\\", "").replace("\\", "/") for x in rows]
print("st files:", len(files), flush=True)

files += ["INDEX_REGISTRY.json", "AUTHOR_LOG.md",
          "_Staging_Raw/2026-12-14/BATTLE_REPORT_MIXED_0740.md",
          "_Staging_Raw/2026-12-14/r214_reg.json",
          "_Staging_Raw/2026-12-14/r214_reg2.json",
          "_Staging_Raw/2026-12-14/r214_reg3.json"]
for nm in TAGS:
    files.append("_Staging_Raw/2026-12-14/r212_%s_written.json" % nm)

tools = ["_r214_pool.py", "_r214_pool2.py", "_r214_pool3.py", "_r214_pool4.py", "_r214_pool5.py",
         "_r212_probe4.py", "_r212_build2.py", "_r212_gate.py", "_r205_verify.py",
         "_r214_s1.py", "_r214_s2.py", "_r214_s3.py", "_r214_s4.py", "_r214_s5.py",
         "_r214_s5b.py", "_r214_s6.py", "_r214_s10.py", "_r214_s11.py", "_r214_s12.py",
         "_r214_s13.py", "_r214_reg2.py", "_r214_reg3.py", "_r214_chkref.py",
         "_r214_bucket.py", "_r214_fix5.py", "_r214_fix10.py", "_r214_fix10b.py",
         "_r214_fix11.py", "_r214_fix11b.py", "_r214_fix12.py", "_r214_order13.py",
         "_r214_mem.py", "_r214_daylog.py", "_r214_push.py"]
for nm in tools:
    files.append("_tools/" + nm)

seen, uniq = set(), []
for f in files:
    if f not in seen:
        seen.add(f)
        uniq.append(f)
files = uniq
print("target files:", len(files), flush=True)

shutil.copy2(os.path.join(LIB, "INDEX_REGISTRY.json"),
             os.path.join(STG, "INDEX_REGISTRY.bak_preR214push.json"))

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
msg = ("R214 MIXED x3 shifts: +300 independent semantics (C181/D119/B0/A0); "
       "registry 10367->10667, unique 9743->10043; buckets B1+37 B2+21 B4+22 B5+22 B6+95 B7+81 B8+22; "
       "300/300 compile gate, 8/8 order retest, 4/4 negative controls as expected, "
       "300/300 dual-implementation (worst 1.48e-15), 614 aux assertions 0 out-of-range, 0 header mismatch; "
       "pools 158+57 candidates, 67 collisions all dropped, no rename padding; "
       "known issue: _oss_cache absent (path A=0), C2ST ledger name blank (path B=0), B3 zero delta")
commit = api("POST", "/git/commits",
             {"message": msg, "tree": tree["sha"], "parents": [ref["object"]["sha"]]})
api("PATCH", "/git/refs/heads/main", {"sha": commit["sha"], "force": True})
print("PUSHED main ->", commit["sha"], "entries", len(entries), "miss", miss, flush=True)
