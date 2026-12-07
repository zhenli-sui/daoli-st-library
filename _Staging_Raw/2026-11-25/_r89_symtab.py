#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R89 跨文件符号表检查 v2（修正 v1 过匹配）。

v1 缺陷：把 STRUCT 成员名、注释里的 TYPE 也当类型定义 → 报出 427 处假重复。
v2 修正：
  - 先剥注释（(* *) 与 //），避免注释内 TYPE 误判；
  - TYPE..END_TYPE 块内先屏蔽 STRUCT..END_STRUCT 区域与 FB/PRG 体，只取块首标识符；
  - 排除临时/打包/备份目录与 *.bak* 文件。
"""
import json
import os
import re

LIB = r"C:\Library"
SKIP_DIRS = {"_tools", "_Staging_Raw", "_archive", ".git", "_tmp_r79", "_tmp_r81",
             "_pkg", "_pkg_r89", "node_modules"}
TYPE_BLOCK = re.compile(r"\bTYPE\b(.*?)\bEND_TYPE\b", re.S | re.I)
STRUCT_REG = re.compile(r"\bSTRUCT\b.*?\bEND_STRUCT\b", re.S | re.I)
# 必须是声明冒号，不能是赋值 :=（v2 曾把枚举成员 eAdjust := 20 误当类型名）
DECL_RE = re.compile(r"(?m)^[ \t]*([A-Za-z_][A-Za-z0-9_]*)[ \t]*:(?!=)")


def strip_comments(s):
    s = re.sub(r"\(\*.*?\*\)", " ", s, flags=re.S)
    s = re.sub(r"//[^\n]*", " ", s)
    return s


def types_in(text):
    """返回文本中定义的全部类型名（去重保序）。"""
    s = strip_comments(text)
    out = []
    for blk in TYPE_BLOCK.findall(s):
        blk = STRUCT_REG.sub(" ", blk)
        for nm in DECL_RE.findall(blk):
            out.append(nm)
    return out


def iter_st():
    for root, dirs, files in os.walk(LIB):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS and not d.startswith("_tmp")]
        if any(os.sep + d + os.sep in root + os.sep for d in SKIP_DIRS):
            continue
        for fn in files:
            if not fn.endswith(".st"):
                continue
            if ".bak" in fn:
                continue
            yield os.path.join(root, fn)


def main():
    stage = r"C:\Library\_Staging_Raw\2026-11-25"
    rows = json.load(open(os.path.join(stage, "_r89_filelist.json"), encoding="utf-8"))
    r89 = {os.path.abspath(r["path"]): r["name"] for r in rows}

    defs = {}
    nfiles = 0
    for fp in iter_st():
        nfiles += 1
        try:
            t = types_in(open(fp, encoding="utf-8", errors="ignore").read())
        except OSError:
            continue
        for nm in set(t):
            defs.setdefault(nm, set()).add(os.path.abspath(fp))

    dup = {k: sorted(v) for k, v in defs.items() if len(v) > 1}
    dup_r89 = {k: v for k, v in dup.items() if any(p in r89 for p in v)}
    enum_dup = {k: v for k, v in dup.items() if k.upper().startswith("E_DL_")}
    enum_dup_r89 = {k: v for k, v in enum_dup.items() if any(p in r89 for p in v)}

    OLD = ["E_DL_BfgCause", "E_DL_CssState", "E_DL_CswCause", "E_DL_CswState",
           "E_DL_DamperState", "E_DL_EscState", "E_DL_GantryState", "E_DL_PurgeState",
           "E_DL_TempUnit", "E_DL_TransferState", "E_DL_UnitMode"]
    known_new = sorted(set(enum_dup_r89) - set(OLD))
    old_still = sorted(set(enum_dup) & set(OLD))

    # 本轮件的类型名 vs registry 存量件
    reg = json.load(open(os.path.join(LIB, "INDEX_REGISTRY.json"), encoding="utf-8"))
    reg_names = {c.get("name") for c in reg["components"]}
    pou_clash = sorted(set(r89.values()) & reg_names)

    out = {
        "st_files_scanned": nfiles,
        "type_names_total": len(defs),
        "dup_total": len(dup),
        "enum_dup_total": len(enum_dup),
        "enum_dup": {k: [os.path.relpath(p, LIB) for p in v] for k, v in sorted(enum_dup.items())},
        "enum_dup_new_this_round": {k: [os.path.relpath(p, LIB) for p in v] for k, v in sorted(enum_dup_r89.items())},
        "old_11_still_open": old_still,
        "new_enum_conflicts_not_in_old11": known_new,
        "dup_involving_r89_count": len(dup_r89),
        "dup_involving_r89": {k: [os.path.relpath(p, LIB) for p in v] for k, v in sorted(dup_r89.items())},
        "r89_pou_name_in_registry": pou_clash,
        "registry_size": len(reg["components"]),
    }
    json.dump(out, open(os.path.join(stage, "_r89_symtab.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)

    print("扫描 .st 件数:", nfiles, "| registry 存量:", len(reg["components"]))
    print("定义的类型名总数:", len(defs), "| 跨文件重复类型名:", len(dup))
    print("E_DL_* ENUM 冲突总数:", len(enum_dup))
    for k, v in sorted(enum_dup.items()):
        tag = " <== 牵涉本轮" if k in enum_dup_r89 else ""
        print("   %-30s %d 处: %s%s" % (k, len(v), ", ".join(os.path.relpath(p, LIB) for p in v), tag))
    print("\n旧账 11 处仍在:", len(old_still), old_still)
    print("本轮新增 ENUM 冲突(不在旧账 11):", known_new or "无")
    print("牵涉本轮的重复类型名合计:", len(dup_r89))
    print("本轮 POU 名与 registry 冲突:", pou_clash or "无")


if __name__ == "__main__":
    main()
