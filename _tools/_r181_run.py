# -*- coding: utf-8 -*-
"""R181 批量落盘 v2：支持 --skip 撤题名单，撞名预检只对保留件做。

用法: python _r181_run.py <mod1> [<mod2> ...] --cls B1 [--skip a,b,c] [--dry]
"""
import io
import os
import sys
import json
import shutil
import importlib.util

sys.path.insert(0, r"C:\Library\_tools")
import _r180_lib as LB
import _r180_gate as GT

LIB = r"C:\Library"
TODAY = "2026-12-12"


def load(mod):
    sp = importlib.util.spec_from_file_location("spec_%d" % abs(hash(mod)), os.path.abspath(mod))
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


def backup(path, tag):
    if not os.path.exists(path):
        return
    d = os.path.join(LIB, "_Staging_Raw", TODAY, "_prewrite_backup")
    os.makedirs(d, exist_ok=True)
    shutil.copy2(path, os.path.join(d, "%s.%s.bak" % (os.path.basename(path), tag)))


def main():
    a = sys.argv[1:]
    cls, dry, skip = "B1", ("--dry" in a), set()
    if "--cls" in a:
        cls = a[a.index("--cls") + 1]
    if "--skip" in a:
        skip = set(x.strip() for x in a[a.index("--skip") + 1].split(",") if x.strip())
    mods = [x for x in a if x.endswith(".py")]
    specs = []
    for md in mods:
        m = load(md)
        got = [s for s in m.SPECS if s["n"] not in skip]
        print("   %s → 保留 %d/%d" % (os.path.basename(md), len(got), len(m.SPECS)))
        specs.extend(got)
    bad = GT.collide(specs)
    print("撞名预检：候选 %d ｜ 命中 %d" % (len(specs), len(bad)))
    for nm, h in bad:
        print("   ✗ %-44s %s" % (nm, " ; ".join(h)))
    if bad:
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
            print("   [dry] %-40s → %s" % (s["n"], s["cat"]))
            continue
        backup(p, "r181")
        path, acc = LB.emit(s, rnd="R181", cls=cls, seq=i)
        out.append(dict(name=s["n"], cat=s["cat"], path=path, tags=s["tags"], acc=acc,
                        origin=s["origin"], sid=s["sid"]))
    if dry:
        return 0
    jf = os.path.join(LIB, "_Staging_Raw", TODAY, "r181_written_%s.json" % cls)
    json.dump(out, io.open(jf, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("写盘 %d 件 → %s" % (len(out), jf))
    return 0


if __name__ == "__main__":
    sys.exit(main())
