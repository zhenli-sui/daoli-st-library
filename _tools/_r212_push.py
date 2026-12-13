# -*- coding: utf-8 -*-
"""R212 定点推 main（REST）：300 件 .st + registry + AUTHOR_LOG + 两份战报 + 本轮工具与规格表。"""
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


B1 = ["a1", "a2", "a3", "b1", "d1", "d2", "t1a", "t1b", "t2"]
B2 = ["s1", "s2", "s3", "s4", "s5", "s6"]
B3 = ["s7", "s8", "s9"]
rows = []
for nm in B1 + B2 + B3:
    p = os.path.join(STG, "r212_%s_written.json" % nm)
    if os.path.exists(p):
        rows += json.load(io.open(p, encoding="utf-8"))
files = [x["path"].replace(LIB + "\\", "").replace("\\", "/") for x in rows]
print("st files:", len(files), flush=True)

files += ["INDEX_REGISTRY.json", "AUTHOR_LOG.md",
          "_Staging_Raw/2026-12-14/BATTLE_REPORT_MIXED_0528.md",
          "_Staging_Raw/2026-12-14/BATTLE_REPORT_MIXED_0542.md",
          "_Staging_Raw/2026-12-14/feishu_r212_b2.md",
          "_Staging_Raw/2026-12-14/feishu_r212_b3.md"]
for nm in B1 + B2 + B3:
    files.append("_Staging_Raw/2026-12-14/r212_%s_written.json" % nm)
for nm in ["r212_all_reg", "r212_b2_reg", "r212_b3_reg"]:
    files.append("_Staging_Raw/2026-12-14/%s.json" % nm)
for nm in ["_r212_pool.py", "_r212_pool2.py", "_r212_pool3.py", "_r212_pool4.py",
           "_r212_pool5.py", "_r212_pool6.py", "_r212_pool7.py", "_r212_probe4.py",
           "_r212_build2.py", "_r212_build3.py", "_r212_gate.py", "_r212_reg.py",
           "_r212_reg2.py", "_r212_regN.py", "_r212_fixsep.py",
           "_r212_a1.py", "_r212_a2.py", "_r212_a3.py", "_r212_d1.py", "_r212_d2.py",
           "_r212_t1a.py", "_r212_t1b.py", "_r212_t2.py", "_r212_b1.py",
           "_r212_s1.py", "_r212_s2.py", "_r212_s3.py", "_r212_s4.py", "_r212_s5.py",
           "_r212_s6.py", "_r212_s7.py", "_r212_s8.py", "_r212_s9.py",
           "_r212_push.py"]:
    files.append("_tools/" + nm)
seen, uniq = set(), []
for f in files:
    if f not in seen:
        seen.add(f)
        uniq.append(f)
files = uniq
print("target files:", len(files), flush=True)

bak = os.path.join(STG, "INDEX_REGISTRY.bak_preR212push.json")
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
             {"message": "R212 MIXED x3 shifts: +300 independent semantics (C92/D202/B6/A0); "
                         "registry 9765->10065, unique 9141->9441; buckets 班3 B1+13 B2+7 B3+14 B5+5 B6+18 B7+5 B8+4; "
                         "300/300 compile gate, 24/24 order retest, 4/4 negative controls x3, "
                         "300/300 dual-implementation (worst 2.10e-16), 596 aux assertions 0 out-of-range, 0 header mismatch; "
                         "481 candidates 181 collisions all dropped/domain-swapped, no rename padding; "
                         "guard closed-form expansion fixes R208 always-false verdict; "
                         "known issue: unit_audit bucket_of lacks DL_Comm->B4 / DL_Diag->B5 mapping",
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
