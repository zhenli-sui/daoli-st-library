# -*- coding: utf-8 -*-
"""R91 备用采集通道：codeload tarball（不耗 core 配额）+ LICENSE 正文核验 + 签名抽取。
   raw.githubusercontent.com 在本机被阻断（timeout），故绕过。
   红区：立即删除落地包，零代码入队。
"""
import io, json, os, re, shutil, subprocess, sys, tarfile, tempfile, urllib.request, datetime, hashlib

sys.path.insert(0, r"C:\Library\_tools")
import oss_harvest as H

REPOS = ["pcdshub/lcls-twincat-vacuum-sim", "pcdshub/lcls-twincat-general",
         "ThorstenBrach/SRCI_CLIENT_PLC", "simatic-ax/LAxisCtrl",
         "FREEZONEX/ia2", "menes97/ayran-mini-fabrika"]
TMP = tempfile.mkdtemp(prefix="r91_", dir=r"C:\Library\_Staging_Raw\2026-11-25")
UA = {"User-Agent": "daoli-oss-hunter/1.0"}

def get(url, timeout=60):
    r = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(r, timeout=timeout) as resp:
        return resp.read()

def classify(text):
    t = text.lower()
    if "gnu affero" in t: return "AGPL-3.0"
    if "gnu lesser general public" in t: return "LGPL-2.1"
    if "gnu general public license" in t: return "GPL-3.0" if "version 3" in t else "GPL-2.0"
    if "apache license" in t: return "Apache-2.0"
    if "mozilla public license" in t: return "MPL-2.0" if "2.0" in t else "MPL-1.1"
    if "eclipse public license" in t: return "EPL-2.0" if "2.0" in t else "EPL-1.0"
    if "bsd 3-clause" in t or ("redistribution and use" in t and "neither the name" in t): return "BSD-3-Clause"
    if "bsd 2-clause" in t or "redistribution and use" in t: return "BSD-2-Clause"
    if "permission is hereby granted, free of charge" in t: return "MIT"
    if "do what the fuck you want" in t: return "WTFPL"
    if "isc" in t[:200] and "permission to use, copy, modify" in t: return "ISC"
    return "NOASSERTION"

names, norm = H.load_registry_names()
fp = H.load_fingerprints()
report = {"repos": {}, "cands": [], "red": [], "unknown": []}

for full in REPOS:
    owner, name = full.split("/")
    rep = {"license": None, "branch": None, "files": 0, "cands": 0, "sha": None}
    report["repos"][full] = rep
    try:
        html = get("https://github.com/%s" % full, 40).decode("utf-8", "replace")
        m = re.search(r'"currentOid":"([0-9a-f]{40})"', html) or re.search(r'/commit/([0-9a-f]{40})', html)
        rep["sha"] = m.group(1) if m else None
    except Exception as e:
        print("  html fail", e)
    blob = None
    for br in ("master", "main", "develop"):
        try:
            blob = get("https://codeload.github.com/%s/tar.gz/refs/heads/%s" % (full, br), 90)
            rep["branch"] = br; break
        except Exception:
            continue
    if not blob:
        print("  TARBALL FAIL", full, flush=True); rep["error"] = "tarball"; continue
    d = os.path.join(TMP, name)
    os.makedirs(d, exist_ok=True)
    tf = tarfile.open(fileobj=io.BytesIO(blob), mode="r:gz")
    tf.extractall(d)
    tf.close()
    root = os.path.join(d, os.listdir(d)[0])
    # LICENSE 正文核验
    lic = "NOASSERTION"
    for fn in ("LICENSE", "LICENSE.md", "LICENSE.txt", "COPYING", "COPYING.txt", "license"):
        p = os.path.join(root, fn)
        if os.path.isfile(p):
            lic = classify(open(p, encoding="utf-8", errors="replace").read())
            rep["license_file"] = fn
            break
    rep["license"] = lic
    tier = H.tier_of(lic)
    rep["tier"] = tier
    print("%-38s br=%-6s lic=%-14s tier=%s" % (full, rep["branch"], lic, tier), flush=True)
    if tier == "red":
        report["red"].append({"repo": full, "license": lic})
        shutil.rmtree(d, ignore_errors=True)   # 红区：删除落地包
        print("   RED -> deleted, zero code", flush=True); continue
    if lic == "NOASSERTION":
        report["unknown"].append(full)
        shutil.rmtree(d, ignore_errors=True)
        print("   unknown license -> reject, deleted", flush=True); continue
    st = []
    for dp, _, fs in os.walk(root):
        for f in fs:
            if f.lower().endswith(H.ST_EXT):
                p = os.path.join(dp, f)
                if os.path.getsize(p) < 220000: st.append(p)
    rep["files"] = len(st)
    for p in st:
        try:
            txt = open(p, encoding="utf-8", errors="replace").read()
        except Exception:
            continue
        txt = H.unwrap_tc_xml(txt)
        rel = os.path.relpath(p, root).replace("\\", "/")
        for s in H.extract_signatures(txt, rel):
            hits, h = H.dedup(s["name"], s["inputs"], names, norm, fp)
            if set(hits) & {"name-exact", "name-normalized"}:
                continue
            c = {"name": s["name"], "kind": s["kind"], "license": lic, "tier": tier,
                 "repo": full, "branch": rep["branch"], "sha": rep["sha"], "path": rel,
                 "signature": ", ".join(s["inputs"][:8]), "loc": s["loc"], "fp": h,
                 "defense_gaps": H.gaps_of(txt),
                 "category": H.guess_category(s["name"], txt), "dup": hits}
            report["cands"].append(c); rep["cands"] += 1
    shutil.rmtree(d, ignore_errors=True)

json.dump(report, open(r"C:\Library\_Staging_Raw\2026-11-25\_r91_mine.json", "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
print("\n=== summary ===")
for k, v in report["repos"].items():
    print("%-38s %-14s %-6s files=%-4s cands=%s" % (k, v.get("license"), v.get("tier"), v.get("files"), v.get("cands")))
print("total cands", len(report["cands"]), "| red", report["red"], "| unknown", report["unknown"])
print("tmp left:", TMP)
