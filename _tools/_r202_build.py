# -*- coding: utf-8 -*-
"""R202 装配器：族 + 参数 → 落盘 + written.json（含撞名二次闸与写前备份）。"""
import io
import json
import os
import sys
import importlib.util

sys.path.insert(0, r"C:\Library\_tools")
import _r180_lib as LB
import _r180_gate as GT
import _r202_fam as FM

LB.VDATE = "2026-12-13"
LIB = r"C:\Library"
TODAY = "2026-12-13"
BACKUP = os.path.join(LIB, "_Staging_Raw", TODAY, "_prewrite_backup")
DEFAULT_DEPS = ("仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译")


def load(mod):
    sp = importlib.util.spec_from_file_location("r202b", os.path.abspath(mod))
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


def mk(it, origin):
    fam, nm, cat, kind, desc, tags, vals = it[0], it[1], it[2], it[3], it[4], it[5], it[6]
    if len(it) > 7 and it[7]:
        origin = it[7]
    f = FM.FAMS[fam]
    body = f["body"].replace("{F}", nm)
    return LB.Q(n=nm, cat=cat, kind=kind, desc=desc, ins=f["ins"], outs=f["outs"],
                body=body, py=f["py"], vec=vals, tags=tags, sid="VS-" + nm,
                ret=f.get("ret", "REAL"), locs=f.get("locs", ()), origin=origin,
                deps=f.get("deps") or DEFAULT_DEPS)


def main():
    a = sys.argv[1:]
    mods = [x for x in a if x.endswith(".py")]
    dry = "--dry" in a
    origin = a[a.index("--origin") + 1] if "--origin" in a else "scenario-synth"
    specs, srcmap = [], {}
    for md in mods:
        m = load(md)
        for it in m.ITEMS:
            specs.append(mk(it, origin))
            srcmap[it[1]] = it[0]
    bad = GT.collide(specs)
    print("撞名二次闸：候选 %d ｜ 命中 %d" % (len(specs), len(bad)))
    for nm, h in bad:
        print("   x %-44s %s" % (nm, " ; ".join(h)))
    if bad:
        return 2
    out, seen = [], set()
    for i, s in enumerate(specs, 1):
        if s["n"].lower() in seen:
            print("   !! 同批重名", s["n"])
            continue
        seen.add(s["n"].lower())
        p = os.path.join(LIB, s["cat"], s["n"] + ".st")
        if dry:
            print("   [dry] %-42s → %s" % (s["n"], s["cat"]))
            continue
        if os.path.exists(p):
            import shutil
            os.makedirs(BACKUP, exist_ok=True)
            shutil.copy2(p, os.path.join(BACKUP, os.path.basename(p) + ".r202.bak"))
            print("   [bak] 已备份既有件", os.path.basename(p))
        path, acc = LB.emit(s, rnd="R202", cls="MIXED", seq=i)
        out.append(dict(name=s["n"], cat=s["cat"], path=path, tags=s["tags"], acc=acc,
                        origin=s["origin"], sid=s["sid"], fam=srcmap.get(s["n"])))
    if dry:
        return 0
    jf = os.path.join(LIB, "_Staging_Raw", TODAY, "r202_written.json")
    json.dump(out, io.open(jf, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("写盘 %d 件 → %s" % (len(out), jf))
    return 0


if __name__ == "__main__":
    sys.exit(main())
