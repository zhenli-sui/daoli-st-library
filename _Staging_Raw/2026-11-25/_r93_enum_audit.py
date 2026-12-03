#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R17 跨文件 ENUM 唯一性检查：新增 4 个复杂件的 ENUM 名/成员名 vs 全库既有枚举。"""
import json
import os
import re
import sys

LIB = r"C:\Library"
SKIP = ("_tools", "_Staging_Raw", "_archive")

NEW_FILES = {
    "E_DL_GcAnchorPhase": r"DL_Motion\FB_DL_GantryCraneAnchoringSeq.st",
    "E_DL_TobCutPhase": r"DL_Process\FB_DL_TobaccoCuttingLineSeq.st",
    "E_DL_EconMode": r"DL_Device\FB_DL_CrahGroupEconomizerSeq.st",
    "E_DL_SandLinePhase": r"DL_Process\FB_DL_MoldingLineSandSeq.st",
}

# TYPE <Name> : ( ... ) ; END_TYPE   —— 允许跨行、允许 := 赋值、允许注释
TYPE_BLOCK = re.compile(
    r"TYPE\s+([A-Za-z_]\w*)\s*:\s*\((.*?)\)\s*;?\s*END_TYPE",
    re.S | re.I,
)
NEW_TYPE_LINE = re.compile(r"TYPE\s+([A-Za-z_]\w*)\s*:\s*\(", re.S | re.I)
COMMENT_BLOCK = re.compile(r"\(\*.*?\*\)", re.S)
COMMENT_LINE = re.compile(r"//[^\n]*")


def strip_comments(s):
    s = COMMENT_BLOCK.sub(" ", s)
    s = COMMENT_LINE.sub(" ", s)
    return s


def parse_enums(text):
    """返回 [(type_name, [members...]), ...]"""
    t = strip_comments(text)
    out = []
    for m in TYPE_BLOCK.finditer(t):
        tname = m.group(1)
        body = m.group(2)
        members = []
        for part in body.split(","):
            part = part.strip()
            if not part:
                continue
            # 去掉 := value 与 : base_type
            name = re.split(r":=|\s*:\s*", part, 1)[0].strip()
            if re.fullmatch(r"[A-Za-z_]\w*", name):
                members.append(name)
        if members:
            out.append((tname, members))
    return out


def iter_st_files():
    for root, dirs, files in os.walk(LIB):
        if any(s in root for s in SKIP):
            continue
        for fn in files:
            if fn.endswith(".st"):
                yield os.path.join(root, fn)


def main():
    # 1) 本轮 4 件
    new_enums = {}
    for tname, rel in NEW_FILES.items():
        p = os.path.join(LIB, rel)
        txt = open(p, encoding="utf-8", errors="ignore").read()
        enums = parse_enums(txt)
        found = dict(enums)
        if tname not in found:
            print("WARN 未在 %s 解析到 %s（实解析到: %s）" % (rel, tname, list(found)))
        new_enums[tname] = found.get(tname, [])

    # 2) 全库既有
    all_files = list(iter_st_files())
    new_abs = {os.path.abspath(os.path.join(LIB, r)) for r in NEW_FILES.values()}
    existing_type_owner = {}   # type name -> file
    existing_member = {}       # member -> set(type names)  (跨所有既有枚举)
    scanned = 0
    for fp in all_files:
        if os.path.abspath(fp) in new_abs:
            continue
        try:
            txt = open(fp, encoding="utf-8", errors="ignore").read()
        except OSError:
            continue
        if "TYPE" not in txt.upper():
            continue
        scanned += 1
        for tname, members in parse_enums(txt):
            existing_type_owner.setdefault(tname, os.path.basename(fp))
            for mb in members:
                existing_member.setdefault(mb, set()).add(tname)

    # 3) 比对
    type_dup = []
    for tname, members in new_enums.items():
        if tname in existing_type_owner:
            type_dup.append({"new": tname, "collides_with_file": existing_type_owner[tname]})

    # 成员重名：区分「同文件跨枚举」以外的库内既有同名成员
    member_dup = []
    for tname, members in new_enums.items():
        for mb in members:
            if mb in existing_member:
                member_dup.append({"enum": tname, "member": mb,
                                   "existing_in": sorted(existing_member[mb])[:4]})

    # 本轮内部成员重名（4 枚举之间）
    intra = {}
    for tname, members in new_enums.items():
        for mb in members:
            intra.setdefault(mb, []).append(tname)
    intra_dup = {k: v for k, v in intra.items() if len(v) > 1}

    total_members = sum(len(v) for v in new_enums.values())
    rep = {
        "new_enums": {k: v for k, v in new_enums.items()},
        "new_enum_count": len(new_enums),
        "new_member_total": total_members,
        "new_member_distinct": len(intra),
        "library_st_files": len(all_files),
        "library_st_with_type": scanned,
        "existing_enum_count": len(existing_type_owner),
        "type_name_dups": type_dup,
        "type_name_dup_count": len(type_dup),
        "member_dups": member_dup,
        "member_dup_count": len(member_dup),
        "intra_new_member_dups": intra_dup,
    }
    out = os.path.join(LIB, "_Staging_Raw", "2026-11-25", "_r93_enum_audit.json")
    json.dump(rep, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)

    print("新增枚举 %d 个 / 成员 %d 处（去重 %d 名）" % (rep["new_enum_count"], total_members, len(intra)))
    print("全库 .st 文件 %d，含 TYPE 的 %d，既有枚举类型 %d 个"
          % (rep["library_st_files"], scanned, len(existing_type_owner)))
    print("ENUM 类型名重名: %d" % len(type_dup))
    for d in type_dup:
        print("   DUP TYPE %s <- %s" % (d["new"], d["collides_with_file"]))
    print("成员名跨文件重名: %d 处" % len(member_dup))
    for d in member_dup:
        print("   DUP MEMBER %-12s in %-22s (既有: %s)"
              % (d["member"], d["enum"], ",".join(d["existing_in"])))
    print("本轮 4 枚举之间成员重名: %d 名" % len(intra_dup))
    for k, v in sorted(intra_dup.items()):
        print("   SHARED %-12s %s" % (k, v))
    print("written", out)


if __name__ == "__main__":
    sys.exit(main())
