# -*- coding: utf-8 -*-
"""R180 批量落盘：读 spec 模块 → 撞名预检 → 备份 → 写盘 → 输出清单。

用法: python _r180_run.py <spec_module.py> [--cls B1] [--dry]
"""
import io
import os
import sys
import json
import shutil
import importlib.util
import datetime

sys.path.insert(0, r"C:\Library\_tools")
import _r180_lib as LB
import _r180_gate as GT

LIB = r"C:\Library"


def load(mod):
    sp = importlib.util.spec_from_file_location("spec", os.path.abspath(mod))
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


def backup(path, tag):
    if not os.path.exists(path):
        return
    d = os.path.join(LIB, "_Staging_Raw", "2026-12-12", "_prewrite_backup")
    os.makedirs(d, exist_ok=True)
    shutil.copy2(path, os.path.join(d, "%s.%s.bak" % (os.path.basename(path), tag)))


def main():
    mod = sys.argv[1]
    cls = "B1"
    dry = "--dry" in sys.argv
    if "--cls" in sys.argv:
        cls = sys.argv[sys.argv.index("--cls") + 1]
    m = load(mod)
    specs = m.SPECS
    bad = GT.collide(specs)
    if bad:
        print("!! 撞名预检 %d 件（必须改题/改名，不得蒙混）" % len(bad))
        for nm, h in bad:
            print("   ✗ %-44s %s" % (nm, " ; ".join(h)))
        if "--force" not in sys.argv:
            return 2
    out, seen = [], set()
    for i, s in enumerate(specs, 1):
        k = s["n"].lower()
        if k in seen:
            print("   !! 同批重名", s["n"])
            continue
        seen.add(k)
        p = os.path.join(LIB, s["cat"], s["n"] + ".st")
        if dry:
            print("   [dry]", s["n"], "→", s["cat"])
            continue
        backup(p, "r180")
        path, acc = LB.emit(s, rnd="R180", cls=cls, seq=i)
        out.append(dict(name=s["n"], cat=s["cat"], path=path, tags=s["tags"], acc=acc,
                        origin=s["origin"], sid=s["sid"]))
    if dry:
        return 0
    jf = os.path.join(LIB, "_Staging_Raw", "2026-12-12", "r180_written_%s.json" % cls)
    json.dump(out, io.open(jf, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("写盘 %d 件 → %s" % (len(out), jf))
    return 0


if __name__ == "__main__":
    sys.exit(main())
