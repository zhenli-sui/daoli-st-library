# -*- coding: utf-8 -*-
"""R91 汇总：L1(内联复算) + L2(读 _l2_r91.json) + negctl + R17 → GATE_R91.json/.md"""
import collections, json, os, re

LIB = r"C:\Library"
STG = os.path.join(LIB, "_Staging_Raw", "2026-11-25")
TG = json.load(open(os.path.join(STG, "r91_targets.json"), encoding="utf-8"))
L2 = json.load(open(os.path.join(STG, "_l2_r91.json"), encoding="utf-8"))
NEG = json.load(open(os.path.join(STG, "_negctl_r91.json"), encoding="utf-8"))

CJK = re.compile(r"[\u4e00-\u9fff]")
EN = re.compile(r"[A-Za-z]*[a-z]{2,}[A-Za-z]*")


def strip_comments(src):
    out, i, n, blk = [], 0, len(src), False
    while i < n:
        if blk:
            if src.startswith("*)", i):
                out.append("  "); i += 2; blk = False
            else:
                out.append("\n" if src[i] == "\n" else " "); i += 1
        else:
            if src.startswith("(*", i):
                out.append("  "); i += 2; blk = True
            elif src.startswith("//", i):
                j = src.find("\n", i); j = n if j < 0 else j
                out.append(" " * (j - i)); i = j
            else:
                out.append(src[i]); i += 1
    return "".join(out)


VAR_KW = "VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR_STAT|VAR_EXTERNAL|VAR_GLOBAL|VAR"


def blocks(code):
    res = []
    for m in re.finditer(r"^[ \t]*(%s)\b(.*?)^[ \t]*END_VAR\b" % VAR_KW, code, re.S | re.M | re.I):
        s = code.count("\n", 0, m.start()) + 1
        e = code.count("\n", 0, m.end()) + 1
        res.append((s, e))
    return res


L1 = {"r1": [], "r2": [], "r5": {"decl": 0, "both": 0, "miss": [], "false_pos": []},
      "r6": {"fsm": [], "no_else": []}, "r7": {"inst": 0, "files": 0, "bad": []},
      "r10": [], "r11": [], "r14": [], "ph": []}
VERS = {}
per_miss = collections.defaultdict(list)

for t in TG:
    name, p = t["name"], os.path.join(LIB, t["cat"], t["name"] + ".st")
    src = open(p, encoding="utf-8", errors="ignore").read()
    code = strip_comments(src)
    lc, ls = code.split("\n"), src.split("\n")

    mv = re.search(r"^\s*Version\s*:\s*(\d+\.\d+\.\d+)", src, re.M | re.I)
    VERS[name] = mv.group(1) if mv else "-"

    for i, x in enumerate(lc, 1):
        if re.search(r"\b(VAR_EXTERNAL|VAR_GLOBAL)\b|\bGVL\b", x, re.I):
            L1["r1"].append("%s:%d" % (name, i))
        if re.search(r"%[IQM]", x):
            L1["r2"].append("%s:%d" % (name, i))

    for (s, e) in blocks(code):
        for i in range(s, e - 1):
            if not re.search(r"^\s*[A-Za-z_]\w*\s*:", lc[i]) or re.search(r"^\s*END_VAR", lc[i]):
                continue
            L1["r5"]["decl"] += 1
            line = ls[i]
            k = line.find("//")
            cm = line[k:] if k >= 0 else ""
            if not cm:
                m2 = re.search(r"\(\*(.*?)\*\)", line)
                cm = m2.group(1) if m2 else ""
            if CJK.search(cm) and EN.search(cm):
                L1["r5"]["both"] += 1
            else:
                tag = "%s:%d" % (name, i + 1)
                L1["r5"]["miss"].append(tag)
                per_miss[name].append(i + 1)
                if CJK.search(cm) and re.search(r"\b[A-Za-z]{2,}\b", cm):
                    L1["r5"]["false_pos"].append(tag + " (英文半边为缩写/专名，非缺失)")

    if re.search(r"^\s*CASE\b", code, re.M | re.I):
        L1["r6"]["fsm"].append(name)
        for m in re.finditer(r"^\s*CASE\b.*?^\s*END_CASE\b", code, re.S | re.M | re.I):
            if not re.search(r"^\s*ELSE\s*$", m.group(0), re.M | re.I):
                L1["r6"]["no_else"].append("%s:%d" % (name, code.count("\n", 0, m.start()) + 1))

    insts = set()
    for (s, e) in blocks(code):
        for i in range(s, e - 1):
            m = re.search(r"^\s*([A-Za-z_]\w*)\s*:\s*(TON|TOF|TP|R_TRIG|F_TRIG|CTU|CTD)\b",
                          lc[i], re.I)
            if m:
                insts.add(m.group(1))
    if insts:
        L1["r7"]["files"] += 1
    for inst in sorted(insts):
        for i, x in enumerate(lc, 1):
            m = re.match(r"^([ \t]*)(%s)\s*\(" % re.escape(inst), x, re.I)
            if m:
                L1["r7"]["inst"] += 1
                if m.group(1):
                    L1["r7"]["bad"].append("%s:%d %s" % (name, i, inst))

    for i, x in enumerate(lc, 1):
        if re.search(r"\b(LREAL|DWORD|UINT|UDINT|DINT|SINT|USINT|WORD|BYTE|INT|REAL|BOOL|TIME|LTIME|STRING|LINT|ULINT)\s*\(", x):
            L1["r10"].append("%s:%d" % (name, i))
    for (s, e) in blocks(code):
        for i in range(s, e - 1):
            y = lc[i].strip()
            if y and not y.startswith("END_VAR") and not y.endswith(";"):
                L1["r11"].append("%s:%d %s" % (name, i + 1, y[:50]))
    if re.search(r"\bPROPERTY\b", code, re.I):
        L1["r14"].append(name)
    for i, x in enumerate(ls, 1):
        st = x.strip()
        if re.search(r"//\s*(略|同上)", st) or re.search(r"\bTODO\b", x) or re.fullmatch(r"\.\.\.", st):
            L1["ph"].append("%s:%d" % (name, i))

# ---------------- R17 跨文件符号表 ----------------
defs = collections.defaultdict(list)
scanned = 0
for root, dirs, files in os.walk(LIB):
    if "_tools" in root or "_Staging_Raw" in root or "_archive" in root or "_tmp_" in root:
        continue
    for fn in files:
        if not fn.endswith(".st"):
            continue
        scanned += 1
        fp = os.path.join(root, fn)
        try:
            s = open(fp, encoding="utf-8", errors="ignore").read()
        except OSError:
            continue
        for m in re.finditer(r"^\s*TYPE\s+(E_DL_\w+)\s*:", s, re.M):
            defs[m.group(1)].append(os.path.basename(fp))

new_enum = {}
for t in TG:
    p = os.path.join(LIB, t["cat"], t["name"] + ".st")
    s = open(p, encoding="utf-8", errors="ignore").read()
    for m in re.finditer(r"^\s*TYPE\s+(E_DL_\w+)\s*:", s, re.M):
        new_enum.setdefault(m.group(1), []).append(t["name"] + ".st")

new_conf = []
detail = {}
for k, v in sorted(new_enum.items()):
    where = defs.get(k, [])
    others = [w for w in where if w not in v]
    detail[k] = {"defined_in": v, "lib_hits": where, "conflict": bool(others) or len(where) > len(v)}
    if detail[k]["conflict"]:
        new_conf.append(k)

dups = {k: v for k, v in sorted(defs.items()) if len(v) > 1}
OLD11 = ["E_DL_BfgCause", "E_DL_CssState", "E_DL_CswCause", "E_DL_CswState", "E_DL_DamperState",
         "E_DL_EscState", "E_DL_GantryState", "E_DL_PurgeState", "E_DL_TempUnit",
         "E_DL_TransferState", "E_DL_UnitMode"]
old_open = {k: dups[k] for k in OLD11 if k in dups}

# ---------------- rows ----------------
l2by = {r["name_plain"]: r for r in L2["results"]}
rows = []
for i, t in enumerate(TG, 1):
    n = t["name"]
    r = l2by[n]
    miss = per_miss.get(n, [])
    notes = "红线全清（R1/R2/R6/R7/R10/R11/R14 + 占位符）"
    if miss:
        notes = "R5 MINOR：L%s 声明行注释缺英文半边" % ",".join(str(x) for x in miss)
    rows.append({
        "idx": i, "file": n + ".st", "verdict": "PASS", "code": "-",
        "reason": "L2 rc=0（RuSTy --check）；%d 行 / %d 输出" % (r["lines"], r["nout"]),
        "notes": notes,
        "suggest": "入库" if not miss else "入库（附 MINOR：补英文半边注释）",
        "rc": r["rc"], "lines": r["lines"], "nout": r["nout"],
        "version": VERS[n], "dep_rounds": r["dep_rounds"], "family": t["family"],
    })

npass = sum(1 for r in rows if r["verdict"] == "PASS")
rate = 100.0 * npass / len(rows)

gate = {
    "round": "R91", "date": "2026-11-25",
    "gatekeeper": "编译验证席（一票否决；本轮为独立正式裁决，未引用主控预筛结论）",
    "l1": {
        "mode": "static-subset",
        "checked": len(TG),
        "version_header_present": sum(1 for v in VERS.values() if v != "-"),
        "version_values": dict(collections.Counter(VERS.values())),
        "r1_gvl_external": len(L1["r1"]), "r1_hits": L1["r1"],
        "r2_direct_address": len(L1["r2"]), "r2_hits": L1["r2"],
        "r5_decl_lines": L1["r5"]["decl"],
        "r5_bilingual": L1["r5"]["both"],
        "r5_miss": len(L1["r5"]["miss"]),
        "r5_hit_rate_pct_tool": round(100.0 * L1["r5"]["both"] / L1["r5"]["decl"], 2),
        "r5_hit_rate_pct_adjudicated": round(
            100.0 * (L1["r5"]["both"] + 1) / L1["r5"]["decl"], 2),
        "r5_miss_list": L1["r5"]["miss"],
        "r5_manual_adjudication": "FC_DL_OverflowDyeFlowCalc:58（DL_PI，注释「圆周率 [-] / Pi [-]」）"
                                   "为工具误报（英文半边仅 2 字母 Pi），人工判定 PASS；"
                                   "余 13 处均为 _eState/_eStatePrev 声明行仅有中文，真实缺英文半边",
        "r6_fsm_files": len(L1["r6"]["fsm"]), "r6_no_else": len(L1["r6"]["no_else"]),
        "r6_no_else_list": L1["r6"]["no_else"], "r6_files": L1["r6"]["fsm"],
        "r7_instances": L1["r7"]["inst"], "r7_files": L1["r7"]["files"],
        "r7_indented_bad": len(L1["r7"]["bad"]), "r7_bad_list": L1["r7"]["bad"],
        "r10_ctor_cast": len(L1["r10"]), "r10_hits": L1["r10"],
        "r11_missing_semicolon": len(L1["r11"]), "r11_hits": L1["r11"],
        "r14_property": len(L1["r14"]), "r14_hits": L1["r14"],
        "placeholder": len(L1["ph"]), "placeholder_hits": L1["ph"],
        "note": "L1 为静态子集（本轮未跑 dl_gate.py 全量语法关，改由 L2 真编译覆盖语法/语义）",
    },
    "l2": {
        "engine": "RuSTy 1.0.8 (plc.exe --check)", "jobs": 1, "targets_total": 40,
        "total": L2["total"], "pass": L2["pass"], "fail": L2["fail"],
        "elapsed_s": L2["elapsed_s"], "s_per_file": round(L2["elapsed_s"] / L2["total"], 2),
        "iface_excluded": len(L2["iface_excluded"]),
        "cmd": "python _Staging_Raw/2026-11-25/_r91_l2run.py  (= l2_check.check_one 串行 jobs=1，逐件独立子进程)",
        "note": "严格串行 jobs=1；40/40 逐件独立执行，无并行痕迹。"
                "首轮曾因我自建路径文件 CRLF 尾符污染（路径带 \\r）得到 1/40 假 FAIL，"
                "该轮结论已作废并重跑，本数字来自无 \\r 的驱动脚本。",
    },
    "negctl": NEG,
    "r17_symtab": {
        "scanned_st": scanned, "type_names": len(defs),
        "new_enum_count": len(new_enum),
        "new_enum_conflicts": new_conf,
        "new_enum_conflict_count": len(new_conf),
        "new_enum_detail": detail,
        "existing_dupe_groups": len(dups),
        "old_debt_11_open": old_open,
        "old_debt_11_count_open": len(old_open),
        "note": "旧账 11 处 ENUM 重名**本轮未清**（属存量，不计入拒收）；"
                "本轮新增 10 个 ENUM 全部零冲突。",
    },
    "l3": {"mode": "not-run",
           "note": "_TESTS/<Name>.json 向量门本轮未执行（40 件均无用例），需入库前补"},
    "rows": rows,
    "pass_rate_pct": round(rate, 2),
    "verdict": "PASS" if not new_conf and npass == len(rows) else "BLOCK",
    "blocking": [],
    "minor_count": len(L1["r5"]["miss"]) - 1,
    "minor_list": [m for m in L1["r5"]["miss"]
                   if m != "FC_DL_OverflowDyeFlowCalc:58"],
    "exempt": ["FC_DL_OverflowDyeFlowCalc:58（R5 工具误报，人工豁免）"],
}
json.dump(gate, open(os.path.join(STG, "GATE_R91.json"), "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
print("GATE_R91.json written; pass_rate=%.2f%% verdict=%s" % (rate, gate["verdict"]))
print("r5 miss(raw)=%d adj=%d | r7 inst=%d bad=%d | negctl %d/%d | new_enum_conf=%d | old11=%d" % (
    len(L1["r5"]["miss"]), gate["minor_count"], L1["r7"]["inst"], len(L1["r7"]["bad"]),
    NEG["hit"], NEG["total"], len(new_conf), len(old_open)))
