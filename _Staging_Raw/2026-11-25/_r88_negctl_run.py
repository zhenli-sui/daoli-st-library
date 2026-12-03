#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""负向对照运行器：与 l2_check.py 完全同一条代码路径（check_one，jobs=1），
额外截获原始 clang 格式输出以取错误码 + 行号。"""
import glob
import json
import os
import re
import sys

sys.path.insert(0, r"C:\Library\_tools")
import l2_check as L  # noqa: E402

D = r"C:\Library\_Staging_Raw\2026-11-25\_negctl"
PICK = ["c1_e006_interface_syntax.st", "c2_e007_method_position.st",
        "c3_e048_stub_missing.st", "mut_a_semicolon.st", "mut_b_undeclared.st"]

_last = {"out": "", "t": ""}
_orig = L.run_check


def _rec(target, deps):
    rc, out = _orig(target, deps)
    _last["out"], _last["t"] = out, target
    return rc, out


L.run_check = _rec
reg = L.load_registry()
ifaces, _ = L.all_interfaces(use_cache=True)

res = []
for fn in PICK:
    p = os.path.join(D, fn)
    r = L.check_one(p, reg, ifaces)
    raw = _last["out"] if _last["t"] == p else ""
    errs = [(int(m.group(1)), m.group(2), m.group(3).strip())
            for m in re.finditer(
                r"^.*?:(\d+):\d+:\{[^}]*\}:\s*error\[(E\d+)\]:\s*(.+)$", raw, re.M)]
    res.append({"file": fn, "verdict": "PASS" if r["pass"] else "FAIL",
                "rc": r["rc"], "errors": errs, "first": r["first_error"]})
    print("%-30s %s  %s" % (fn, "PASS" if r["pass"] else "FAIL",
                            errs[0] if errs else r["first_error"]), flush=True)

json.dump(res, open(r"C:\Library\_Staging_Raw\2026-11-25\_r88_negctl.json", "w",
                    encoding="utf-8"), ensure_ascii=False, indent=1)
