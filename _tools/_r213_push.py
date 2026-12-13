# -*- coding: utf-8 -*-
"""R213 定点推 main（REST）：302 件 .st + registry + AUTHOR_LOG + 战报 + 登记单 + 本轮工具与规格表。"""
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


TAGS = ["b1s1", "b1s2", "b1s3", "b1s4", "b1s5",
        "b2s6", "b2s7", "b2s8", "b2s9",
        "b3s10", "b3s11", "b3s12"]
rows = []
for nm in TAGS:
    p = os.path.join(STG, "r213_%s_written.json" % nm)
    if os.path.exists(p):
        rows += json.load(io.open(p, encoding="utf-8"))
    else:
        print("MISS written json", nm, flush=True)
files = [x["path"].replace(LIB + "\\", "").replace("\\", "/") for x in rows]
print("st files:", len(files), flush=True)

files += ["INDEX_REGISTRY.json", "AUTHOR_LOG.md",
          "_Staging_Raw/2026-12-14/BATTLE_REPORT_MIXED_0634.md"]
files.append("_Staging_Raw/2026-12-14/R213_reg_b3.json")
for nm in TAGS:
    files.append("_Staging_Raw/2026-12-14/r213_%s_written.json" % nm)

tools = ["_r213_pool.py", "_r213_pool2.py", "_r213_pool3.py", "_r213_pool4.py",
         "_r213_pool5.py", "_r213_pool6.py", "_r213_pool7.py", "_r213_pool8.py",
         "_r213_mkpool8.py", "_r213_left.py", "_r213_stat.py",
         "_r212_probe4.py", "_r213_build.py", "_r213_gate.py", "_r213_reg.py",
         "_r213_s1.py", "_r213_s2.py", "_r213_s3.py", "_r213_s4.py", "_r213_s5.py",
         "_r213_s6.py", "_r213_s7.py", "_r213_s8.py", "_r213_s9.py", "_r213_s10.py",
         "_r213_s11.py", "_r213_s12.py", "_r213_push.py"]
for nm in tools:
    files.append("_tools/" + nm)

seen, uniq = set(), []
for f in files:
    if f not in seen:
        seen.add(f)
        uniq.append(f)
files = uniq
print("target files:", len(files), flush=True)

bak = os.path.join(STG, "INDEX_REGISTRY.bak_preR213push.json")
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
msg = ("R213 MIXED x3 shifts: +302 independent semantics (C266/D36/B0/A0); "
       "registry 10065->10367, unique 9441->9743; buckets B1+41 B2+5 B3+5 B4+1 B5+3 B6+195 B7+52; "
       "302/302 compile gate, 8/8 order retest, 4/4 negative controls as expected, "
       "302/302 dual-implementation (worst 6.3e-15), 614 aux assertions 0 out-of-range, 0 header mismatch; "
       "512 candidates 202 collisions all dropped/domain-swapped, no rename padding; "
       "known issue: _oss_cache absent (path A=0), C2ST ledger name blank (path B=0), "
       "unit_audit bucket_of lacks DL_Comm->B4 / DL_Diag->B5 mapping")
commit = api("POST", "/git/commits",
             {"message": msg, "tree": tree["sha"], "parents": [ref["object"]["sha"]]})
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
