# -*- coding: utf-8 -*-
"""R205 数值回代复核：主值第二实现（代数排列不同）+ 副输出量级断言 + 文件头向量一致性。

用法: python _r205_verify.py _r205_s1.py [...] [--tol 1e-6]
"""
import importlib.util
import io
import math
import os
import re
import sys

LIB = r"C:\Library"


def load(md):
    sp = importlib.util.spec_from_file_location("v_" + os.path.basename(md)[:-3], os.path.abspath(md))
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


def expand(asg, ret):
    sub = {}
    for nm, st, py, cm in asg:
        e = py
        for k in sorted(sub, key=len, reverse=True):
            e = re.sub(r"\b%s\b" % k, "(" + sub[k] + ")", e)
        sub[nm] = e
    return sub[ret]


def ev(expr, vec):
    sys.path.insert(0, r"C:\Library\_tools")
    from _r208_lib import to_py
    return eval(to_py(expr), {"__builtins__": {}, "math": math, "min": min, "max": max,
                              "abs": abs, "int": int, "float": float, "round": round}, dict(vec))


def fmt(v):
    if abs(v) >= 1e5 or (abs(v) < 1e-3 and v != 0.0):
        return "%.6g" % v
    return ("%.6f" % v).rstrip("0").rstrip(".")


def main():
    a = sys.argv[1:]
    mods = [x for x in a if x.endswith(".py")]
    tol = float(a[a.index("--tol") + 1]) if "--tol" in a else 1e-6
    tot = ok = auxn = auxbad = 0
    headbad = []
    worst = 0.0
    for md in mods:
        for it in load(md).ITEMS:
            tot += 1
            v = it["vec"]
            p1 = expand(it["asg"], it["ret"])
            v1 = ev(p1, v)
            v2 = ev(it["sec"], v)
            rel = abs(v1 - v2) / max(1e-12, abs(v1))
            worst = max(worst, rel)
            good = rel <= tol
            ab = []
            for nm, ex, lo, hi in it.get("aux", []):
                auxn += 1
                x = ev(ex, v)
                if not (lo <= x <= hi):
                    auxbad += 1
                    ab.append("%s=%s 越界[%g,%g]" % (nm, fmt(x), lo, hi))
            p = os.path.join(LIB, it["cat"], it["n"] + ".st")
            if os.path.exists(p):
                txt = io.open(p, encoding="utf-8", errors="ignore").read()
                m = re.search(r"代入 .*? → ([-\d.eE+]+)（", txt)
                if not m or abs(float(m.group(1)) - v1) > max(1e-9, abs(v1) * 1e-5):
                    headbad.append(it["n"])
            else:
                headbad.append(it["n"] + "(missing)")
            if good and not ab:
                ok += 1
            else:
                print("  !! %-42s rel=%.2e %s" % (it["n"], rel, " ".join(ab)))
    print("主值双实现 %d/%d 一致（worst rel=%.2e, tol=%.0e）｜副输出断言 %d 项 / 越界 %d ｜头注释不一致 %d %s"
          % (ok, tot, worst, tol, auxn, auxbad, len(headbad), headbad[:4]))
    return 0 if (ok == tot and auxbad == 0 and not headbad) else 1


if __name__ == "__main__":
    sys.exit(main())
