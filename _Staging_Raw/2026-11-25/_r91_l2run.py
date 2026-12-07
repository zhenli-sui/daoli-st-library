# -*- coding: utf-8 -*-
"""R91 串行 L2 驱动：直读 r91_targets.json，逐件调 l2_check.check_one（jobs=1）。"""
import json, os, re, sys, time

sys.path.insert(0, r"C:\Library\_tools")
import l2_check as L

TG = json.load(open(r"C:\Library\_Staging_Raw\2026-11-25\r91_targets.json", encoding="utf-8"))
out = []
reg = L.load_registry()
ifaces, excl = L.all_interfaces(use_cache=True)
t0 = time.time()
for t in TG:
    p = os.path.join(r"C:\Library", t["cat"], t["name"] + ".st")
    r = L.check_one(p, reg, ifaces)
    src = open(p, encoding="utf-8", errors="ignore").read()
    r["lines"] = src.count("\n") + 1
    r["nout"] = len(re.findall(r"^\s*[A-Za-z_]\w*\s*:\s*\w+.*;", src, re.M)) and len(
        re.findall(r"^(\w[\w\s,]*):\s*(?:ARRAY[^;]*)?[A-Za-z_]\w*\s*(?::=.*)?;", src, re.M))
    # 精确统计 VAR_OUTPUT 段内声明数
    m = re.search(r"VAR_OUTPUT(.*?)END_VAR", src, re.S | re.I)
    r["nout"] = 0
    if m:
        r["nout"] = len([x for x in re.findall(r"^\s*([A-Za-z_]\w*)\s*:", m.group(1), re.M)])
    r["no"] = t["no"]
    r["name_plain"] = t["name"]
    r["family"] = t["family"]
    r["tier"] = t["tier"]
    out.append(r)
    print("  [%2d/%d] rc=%s %s %s" % (t["no"], len(TG), r["rc"], t["name"],
                                      r["first_error"][:70]), flush=True)
el = time.time() - t0
npass = sum(1 for r in out if r["pass"])
json.dump({"total": len(out), "pass": npass, "fail": len(out) - npass,
           "jobs": 1, "elapsed_s": round(el, 2), "iface_excluded": excl,
           "results": out},
          open(r"C:\Library\_Staging_Raw\2026-11-25\_l2_r91.json", "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
print("PASS=%d FAIL=%d TOTAL=%d elapsed=%.2fs (%.2fs/file)" % (
    npass, len(out) - npass, len(out), el, el / len(out)))
