#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R90 负向对照运行器 —— 与 l2_check.py 完全同一代码路径（check_one，jobs=1 串行）。
额外截获原始输出以取错误码 + 行号；并附一组「去桩」实验证明缺桩声明会报错。
"""
import json
import os
import re
import subprocess
import sys

sys.path.insert(0, r"C:\Library\_tools")
import l2_check as L  # noqa: E402

D = r"C:\Library\_Staging_Raw\2026-11-25\_negctl"
PICK = [("c1_no_end_method.st", "缺 END_METHOD", "E006"),
        ("c2_method_after_body.st", "METHOD 位置错（置于代码体后）", "any"),
        ("c3_unknown_type.st", "未知类型 E_DL_NoSuchType", "E052"),
        ("c4_undeclared.st", "使用未声明标识符", "E048"),
        ("c5_no_end_if.st", "缺 END_IF（开闭不配平）", "any")]

_last = {"out": "", "t": ""}
_orig = L.run_check


def _rec(target, deps):
    rc, out = _orig(target, deps)
    _last["out"], _last["t"] = out, target
    return rc, out


L.run_check = _rec
reg = L.load_registry()
ifaces, _ = L.all_interfaces(use_cache=True)

ERR = re.compile(r"^.*?:(\d+):\d+:\{[^}]*\}:\s*error\[(E\d+)\]:\s*(.+)$", re.M)
res = []
for fn, desc, exp in PICK:
    p = os.path.join(D, fn)
    r = L.check_one(p, reg, ifaces)            # 与主闸同一函数、同串行
    raw = _last["out"] if _last["t"] == p else ""
    errs = [(int(m.group(1)), m.group(2), m.group(3).strip()[:100])
            for m in ERR.finditer(raw)]
    codes = [e[1] for e in errs]
    hit = len(errs) > 0 and (exp == "any" or exp in codes)
    res.append({"file": fn, "desc": desc, "expect": exp,
                "verdict": "PASS" if r["pass"] else "FAIL", "rc": r["rc"],
                "codes": codes, "errors": errs, "expected_hit": hit})
    print("%-26s 期望=%-5s 实际裁决=%-4s rc=%-3s codes=%-18s 命中=%s  %s"
          % (fn, exp, "PASS" if r["pass"] else "FAIL", r["rc"], ",".join(codes) or "-",
             "YES" if hit else "NO", errs[0][2] if errs else r["first_error"][:60]),
          flush=True)

# 去桩实验：同一真实件不加 iec_std_stub.st → 缺桩声明应报错
realp = r"C:\Library\DL_Process\FB_DL_RoMembraneFlushSeq.st"
p = subprocess.run([L.RUSTY, "--check", "--error-format", "clang", realp],
                   capture_output=True, text=True, encoding="utf-8", errors="ignore")
errs = [(int(m.group(1)), m.group(2), m.group(3).strip()[:100])
        for m in ERR.finditer((p.stdout or "") + (p.stderr or ""))]
nstub = {"file": "NO_STUB::FB_DL_RoMembraneFlushSeq.st", "desc": "缺桩声明（去掉 iec_std_stub.st）",
         "rc": p.returncode, "codes": sorted(set(e[1] for e in errs)),
         "errors": errs[:6], "expected_hit": p.returncode != 0}
res.append(nstub)
print("%-26s 期望=报错  rc=%-3s codes=%s  %s"
      % ("NO_STUB 真实件", p.returncode, ",".join(nstub["codes"]) or "-",
         errs[0][2] if errs else "(no error)"), flush=True)

json.dump(res, open(r"C:\Library\_Staging_Raw\2026-11-25\_r90_negctl.json", "w",
                    encoding="utf-8"), ensure_ascii=False, indent=1)
print("\nhit %d / %d" % (sum(1 for r in res if r["expected_hit"]), len(res)))
