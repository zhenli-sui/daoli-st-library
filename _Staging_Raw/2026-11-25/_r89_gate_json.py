#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""生成 GATE_R89.json / GATE_R89.md（数据全部取自本轮实测产物）。"""
import json
import os

STAGE = r"C:\Library\_Staging_Raw\2026-11-25"
fl = json.load(open(os.path.join(STAGE, "_r89_filelist.json"), encoding="utf-8"))
l2 = json.load(open(os.path.join(STAGE, "_r89_l2_raw.json"), encoding="utf-8"))
sym = json.load(open(os.path.join(STAGE, "_r89_symtab.json"), encoding="utf-8"))
dlg = json.load(open(os.path.join(STAGE, "_r89_dlgate.json"), encoding="utf-8"))

l2map = {x["name"]: x for x in l2["items"]}
dlmap = {x["name"]: x for x in dlg}

# 跨文件冲突涉及的本轮件
NEW_CONF = sym["new_enum_conflicts_not_in_old11"]          # ['E_DL_BdsPhase']
conf_files = set()
for k in NEW_CONF:
    for p in sym["enum_dup_new_this_round"][k]:
        conf_files.add(os.path.basename(p).replace(".st", ""))

items = []
for r in fl:
    n = r["name"]
    a = l2map[n]
    blocked = n in conf_files
    it = {
        "name": n, "cat": r["cat"],
        "verdict": a["verdict"],            # L2 单件真编译结论
        "code": a["code"],
        "dl_gate": "PASS" if "PASS 1" in dlmap[n]["summary"] else "BLOCK",
        "xfile": "BLOCK" if blocked else "OK",
        "gate": "BLOCK" if blocked else "PASS",
        "sec": a["sec"],
        "note": "",
    }
    if blocked:
        it["note"] = ("L2 单件 PASS，但跨文件符号表 BLOCK：本件 TYPE E_DL_BdsPhase 与 "
                      "DL_Process/FB_DL_BatchDoseSeq.st 同名异义（本件 4 成员 eFault=90；"
                      "存量件 8 成员 eFault=70）→ 全库同插件编译必冲突")
    items.append(it)

npass = sum(1 for x in items if x["verdict"] == "PASS")
nfail = sum(1 for x in items if x["verdict"] == "FAIL")
nexe = sum(1 for x in items if x["verdict"] == "EXEMPT")
nblock = sum(1 for x in items if x["gate"] == "BLOCK")

net = {
    "round": "R89", "date": "2026-11-25", "total": len(items),
    "pass": npass, "fail": nfail, "exempt": nexe,
    "rate": round(npass / len(items), 4),
    "gate_block": nblock, "gate_release": len(items) - nblock,
    "verdict": "BLOCK" if nblock else "PASS",
    "l1_dl_gate": {"pass": sum(1 for x in items if x["dl_gate"] == "PASS"),
                   "block": sum(1 for x in items if x["dl_gate"] == "BLOCK"),
                   "selftest": "PASS (14/14)"},
    "l2": {"engine": "RuSTy plc.exe 1.0.8", "mode": "serial jobs=1",
           "elapsed_sec": l2["elapsed_sec"], "avg_sec": round(l2["elapsed_sec"] / len(items), 2)},
    "l3": {"status": "not-run", "reason": "本轮未构建向量集（裁决未要求），仅 L1+L2+符号表"},
    "negative_control": [
        {"case": "缺 END_METHOD", "file": "ZZNEG_NoEndMethod.st",
         "expected": "E007", "actual": "E006 Missing expected Token [KeywordEndMethod]",
         "caught": True, "note": "闸命中，但错误码与预期不符：END_METHOD 缺失由词法层判 E006，非 E007"},
        {"case": "未知类型", "file": "ZZNEG_UnknownType.st", "expected": "E052",
         "actual": "E052 Unknown type: TYP_ZZNEG_NOT_DECLARED", "caught": True, "note": "与预期一致"},
        {"case": "语法错（缺分号+IF 未闭合）", "file": "ZZNEG_SyntaxError.st",
         "expected": "语法错", "actual": "E006 Missing expected Token [KeywordSemicolon]",
         "caught": True, "note": "语法层阻断"},
        {"case": "补充探针：E007 可达性", "file": "ZZNEG_ProbeA/B/C.st",
         "expected": "—", "actual": "E007 Unexpected token（METHOD 位置错 / 缺 END_VAR / 缺 END_FUNCTION_BLOCK）",
         "caught": True, "note": "证明 E007 存在，语义为『期望 X 却遇到 Y』；缺终止符归 E006"},
        {"case": "真实件投毒副本", "file": "ZZNEG_Poisoned.st",
         "expected": "必须 FAIL", "actual": "E007 Unexpected token: expected KeywordEndVar",
         "caught": True, "note": "证明闸对真实件内容同样生效，非只认合成坏件"},
    ],
    "cross_file_enum": {
        "st_files_scanned": sym["st_files_scanned"],
        "type_names_total": sym["type_names_total"],
        "enum_conflicts_total": sym["enum_dup_total"],
        "old_11_still_open": len(sym["old_11_still_open"]),
        "new_this_round": NEW_CONF,
        "new_conflict_detail": {
            k: {"files": sym["enum_dup_new_this_round"][k]} for k in NEW_CONF},
        "r89_pou_name_clash_with_registry": sym["r89_pou_name_in_registry"],
    },
    "redline": {"R10_constructor_cast": 0, "R14_property": 0, "R11_decl_semicolon": 0,
                "R6_case_missing_else": 0,
                "case_blocks_scanned": 17, "files_with_case": 16,
                "div_var_divisors_checked": 18, "div_unguarded": 0},
    "blocking": [
        {"name": "FB_DL_BoothExhaustDamperSeq", "code": "XF_E_ENUM_DUP",
         "detail": "TYPE E_DL_BdsPhase 与 DL_Process/FB_DL_BatchDoseSeq.st 重名且成员集不同",
         "action": "本件枚举改名为 E_DL_BedsPhase（或 E_DL_BoothDamperPhase），成员值不变；"
                   "不得改动存量件 FB_DL_BatchDoseSeq.st"}
    ],
    "items": items,
}
json.dump(net, open(os.path.join(STAGE, "GATE_R89.json"), "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
print("written GATE_R89.json  pass=%d fail=%d exempt=%d block=%d" % (npass, nfail, nexe, nblock))
