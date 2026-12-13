# -*- coding: utf-8 -*-
"""写盘前预检：主值双实现、副输出量级断言、守卫自洽（不落盘）。"""
import importlib.util
import math
import os
import sys

sys.path.insert(0, r"C:\Library\_tools")
from _r208_lib import to_py
from _r205_verify import expand

LIB = r"C:\Library"


def load(md):
    sp = importlib.util.spec_from_file_location("q_" + os.path.basename(md)[:-3], os.path.abspath(md))
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


def ev(e, vec):
    return eval(to_py(e), {"__builtins__": {}, "math": math, "min": min, "max": max,
                           "abs": abs, "int": int, "float": float, "round": round}, dict(vec))


def main():
    bad = 0
    for md in sys.argv[1:]:
        for it in load(md).ITEMS:
            v = it["vec"]
            v1 = ev(expand(it["asg"], it["ret"]), v)
            v2 = ev(it["sec"], v)
            rel = abs(v1 - v2) / max(1e-12, abs(v1))
            msgs = []
            if rel > 1e-9:
                msgs.append("rel=%.2e" % rel)
            for nm, ex, lo, hi in it.get("aux", []):
                x = ev(ex, v)
                if not (lo <= x <= hi):
                    msgs.append("%s=%g 越界[%g,%g]" % (nm, x, lo, hi))
            if msgs:
                bad += 1
                print("  !! %-42s %s (v1=%g v2=%g)" % (it["n"], " ".join(msgs), v1, v2))
    print("预检 %s：异常 %d" % ("/".join(os.path.basename(x) for x in sys.argv[1:]), bad))
    return 0 if bad == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
