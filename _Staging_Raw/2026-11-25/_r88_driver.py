#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R88 串行裁决驱动：逐件调用 l2_check.check_one（jobs 恒为 1），
并截获每件最终轮的 RuSTy 原始输出（clang 格式，含 file:line:col），
便于报告中给出精确行号。不修改任何 .st 源文件。
"""
import json
import os
import re
import sys
import time

sys.path.insert(0, r"C:\Library\_tools")
import l2_check as L  # noqa: E402

STAGE = r"C:\Library\_Staging_Raw\2026-11-25"
_targets = json.load(open(os.path.join(STAGE, "r88_targets.json"), encoding="utf-8"))

_last = {"out": "", "target": ""}
_orig_run_check = L.run_check


def _rec(target, deps):
    rc, out = _orig_run_check(target, deps)
    _last["out"] = out
    _last["target"] = target
    return rc, out


L.run_check = _rec

reg = L.load_registry()
ifaces, excluded = L.all_interfaces(use_cache=True)
print("iface: good=%d excluded=%d" % (len(ifaces), len(excluded)), flush=True)

rows = []
t0 = time.time()
for i, meta in enumerate(_targets, 1):
    path = os.path.join(r"C:\Library", meta["cat"], meta["name"] + ".st")
    _ts = time.time()
    r = L.check_one(path, reg, ifaces)
    raw = _last["out"] if _last["target"] == path else ""
    errs = []
    for m in re.finditer(r"^(.*?):(\d+):(\d+):\s*error\[(E\d+)\]:\s*(.+)$", raw, re.M):
        errs.append({"line": int(m.group(2)), "col": int(m.group(3)),
                     "code": m.group(4), "msg": m.group(5).strip()})
    rows.append({"idx": i, "name": meta["name"], "cat": meta["cat"],
                 "rc": r["rc"], "pass": r["pass"],
                 "first_error": r["first_error"], "errors": errs,
                 "dep_rounds": r["dep_rounds"],
                 "secs": round(time.time() - _ts, 2), "raw": raw})
    print("%02d %-42s %s %s" % (i, meta["name"], "PASS" if r["pass"] else "FAIL",
                                r["first_error"]), flush=True)

total = round(time.time() - t0, 2)
out = {"round": "R88", "date": "2026-11-25", "jobs": 1, "total_secs": total,
       "iface_good": len(ifaces), "iface_excluded": [os.path.basename(x) for x in excluded],
       "rows": rows}
with open(os.path.join(STAGE, "_r88_raw.json"), "w", encoding="utf-8") as f:
    json.dump(out, f, ensure_ascii=False, indent=1)

np_ = sum(1 for r in rows if r["pass"])
print("\nPASS=%d FAIL=%d TOTAL=%d SECS=%.2f AVG=%.2f"
      % (np_, len(rows) - np_, len(rows), total, total / len(rows)))
