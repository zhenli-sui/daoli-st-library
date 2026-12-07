#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R90 跨文件符号表检查 —— 继承 _r89_symtab.py v2 口径（剥注释 / 屏蔽 STRUCT 体 / 排除临时目录）。

目的：
1) 6 个新 ENUM（E_DL_RoFlushState 等）是否与存量全库重名；
2) 40 件内部彼此之间类型名是否重复；
3) 同时产出全部 TYPE 定义索引，供 R17 红线裁决。
只读，不写任何源文件。
"""
import json
import os
import re

LIB = r"C:\Library"
STAGE = r"C:\Library\_Staging_Raw\2026-11-25"
SKIP_DIRS = {"_tools", "_Staging_Raw", "_archive", ".git", "_pkg", "_pkg_r89",
             "node_modules", "_negctl", "_dlgate", "_dlgate_r2"}
TYPE_BLOCK = re.compile(r"\bTYPE\b(.*?)\bEND_TYPE\b", re.S | re.I)
STRUCT_REG = re.compile(r"\bSTRUCT\b.*?\bEND_STRUCT\b", re.S | re.I)
DECL_RE = re.compile(r"(?m)^[ \t]*([A-Za-z_][A-Za-z0-9_]*)[ \t]*:(?!=)")
NEW_ENUMS = ["E_DL_RoFlushState", "E_DL_AcmState", "E_DL_CgtState",
             "E_DL_FbtState", "E_DL_RpqwState", "E_DL_LztState"]


def strip_comments(s):
    s = re.sub(r"\(\*.*?\*\)", " ", s, flags=re.S)
    s = re.sub(r"//[^\n]*", " ", s)
    return s


def types_in(text):
    s = strip_comments(text)
    out = []
    for blk in TYPE_BLOCK.findall(s):
        blk = STRUCT_REG.sub(" ", blk)
        for nm in DECL_RE.findall(blk):
            out.append(nm)
    return out


def iter_st():
    for root, dirs, files in os.walk(LIB):
        dirs[:] = [d for d in dirs
                   if d not in SKIP_DIRS and not d.startswith("_tmp")]
        for fn in files:
            if fn.endswith(".st") and ".bak" not in fn:
                yield os.path.join(root, fn)


def main():
    names40 = [l for l in open(os.path.join(STAGE, "_r90_files.txt")).read().split("\n") if l]
    tgt = {os.path.abspath(os.path.join(LIB, "DL_Process", n + ".st")): n for n in names40}

    defs = {}   # typename -> [(path, in_r90)]
    nfiles = 0
    for fp in iter_st():
        nfiles += 1
        try:
            txt = open(fp, encoding="utf-8", errors="ignore").read()
        except OSError:
            continue
        if "TYPE" not in txt.upper():
            continue
        ap = os.path.abspath(fp)
        for t in types_in(txt):
            defs.setdefault(t, []).append((ap, ap in tgt))

    def rel(p):
        return os.path.relpath(p, LIB)

    report = {"scanned_st_files": nfiles, "total_type_names": len(defs)}

    # 1) 6 个新 ENUM 归属与冲突
    en = {}
    for e in NEW_ENUMS:
        rows = defs.get(e, [])
        in40 = [r for r in rows if r[1]]
        other = [r for r in rows if not r[1]]
        en[e] = {"total_defs": len(rows),
                 "defined_in_r90": [rel(r[0]) for r in in40],
                 "existing_elsewhere": [rel(r[0]) for r in other],
                 "conflict": len(rows) > 1}
    report["new_enums"] = en
    report["new_enum_conflicts"] = [e for e, v in en.items() if v["conflict"]]
    report["new_enum_undefined"] = [e for e, v in en.items() if v["total_defs"] == 0]

    # 2) 40 件内部互相重名（同名类型被两个及以上 R90 件定义）
    intra = {}
    for t, rows in defs.items():
        r90 = [r for r in rows if r[1]]
        if len(r90) > 1:
            intra[t] = [rel(r[0]) for r in r90]
    report["intra_r90_dupes"] = intra

    # 3) 任何类型名与存量重名（新件 vs 非新件）
    cross = {}
    for t, rows in defs.items():
        r90 = [r for r in rows if r[1]]
        old = [r for r in rows if not r[1]]
        if r90 and old:
            cross[t] = {"r90": [rel(r[0]) for r in r90],
                        "old": [rel(r[0]) for r in old]}
    report["r90_vs_existing"] = cross

    # 4) 40 件定义的全部类型清单（供审计）
    per40 = {}
    for t, rows in defs.items():
        for p, is40 in rows:
            if is40:
                per40.setdefault(os.path.basename(p), []).append(t)
    report["per_file_types"] = per40

    with open(os.path.join(STAGE, "_r90_symtab.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, ensure_ascii=False, indent=1)

    print("扫描 .st 文件数:", nfiles, "| 类型名总数:", len(defs))
    print("\n== 6 个新 ENUM ==")
    for e in NEW_ENUMS:
        v = en[e]
        print("%-22s defs=%d  40件内=%s  存量=%s  %s"
              % (e, v["total_defs"], v["defined_in_r90"], v["existing_elsewhere"] or "-",
                 "CONFLICT" if v["conflict"] else ("UNDEFINED" if v["total_defs"] == 0 else "OK")))
    print("\n== 40 件内部互相重名 ==", json.dumps(intra, ensure_ascii=False) if intra else "无")
    print("\n== 新件与存量跨文件重名 ==", json.dumps(cross, ensure_ascii=False) if cross else "无")


if __name__ == "__main__":
    main()
