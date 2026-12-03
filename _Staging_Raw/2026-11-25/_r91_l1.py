# -*- coding: utf-8 -*-
"""R91 L1 静态子集：R1/R2/R5/R6/R7/R10/R11/R14 + 占位符。逐条给文件+行号。"""
import json, os, re, sys

TG = json.load(open(r"C:\Library\_Staging_Raw\2026-11-25\r91_targets.json", encoding="utf-8"))
CJK = re.compile(r"[\u4e00-\u9fff]")
LAT = re.compile(r"[A-Za-z]{2,}")


def strip_comments(src):
    """把 (* *) 与 // 注释内容替换为空格，保留行号与列位置。"""
    out = []
    i, n = 0, len(src)
    in_blk = False
    while i < n:
        if in_blk:
            if src.startswith("*)", i):
                out.append("  "); i += 2; in_blk = False
            else:
                out.append("\n" if src[i] == "\n" else " "); i += 1
        else:
            if src.startswith("(*", i):
                out.append("  "); i += 2; in_blk = True
            elif src.startswith("//", i):
                j = src.find("\n", i)
                j = n if j < 0 else j
                out.append(" " * (j - i)); i = j
            else:
                out.append(src[i]); i += 1
    return "".join(out)


def blocks(code, kw_re):
    """返回 [(start_line, end_line, inner_text)]"""
    res = []
    for m in re.finditer(r"^[ \t]*(%s)\b(.*?)^[ \t]*END_VAR\b" % kw_re, code, re.S | re.M | re.I):
        s = code.count("\n", 0, m.start()) + 1
        e = code.count("\n", 0, m.end()) + 1
        res.append((s, e, m.group(0)))
    return res


VAR_KW = "VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR_STAT|VAR_EXTERNAL|VAR_GLOBAL|VAR"

rep = {"r1": [], "r2": [], "r5": {"decl": 0, "both": 0, "miss": []},
       "r6": {"fsm": [], "no_else": []}, "r7": {"inst": 0, "bad": []},
       "r10": [], "r11": [], "r14": [], "ph": []}

for t in TG:
    name = t["name"]
    p = os.path.join(r"C:\Library", t["cat"], name + ".st")
    src = open(p, encoding="utf-8", errors="ignore").read()
    code = strip_comments(src)
    lines_src = src.split("\n")
    lines_code = code.split("\n")

    # R1 GVL / VAR_EXTERNAL / VAR_GLOBAL
    for i, ln in enumerate(lines_code, 1):
        if re.search(r"\b(VAR_EXTERNAL|VAR_GLOBAL)\b", ln, re.I):
            rep["r1"].append("%s:%d %s" % (name, i, ln.strip()[:70]))

    # R2 直接寻址 %I %Q %M
    for i, ln in enumerate(lines_code, 1):
        if re.search(r"%[IQM]", ln):
            rep["r2"].append("%s:%d %s" % (name, i, ln.strip()[:70]))

    # R5 声明行同行中英双语注释（lines_* 为 0 基；s 为 1 基起始行号）
    for (s, e, _blk) in blocks(code, VAR_KW):
        for i in range(s, e - 1):          # i = 0-based index，对应 1-based 行号 i+1
            lc = lines_code[i] if i < len(lines_code) else ""
            if not re.search(r"^\s*[A-Za-z_]\w*\s*:", lc) or re.search(r"^\s*END_VAR", lc):
                continue
            rep["r5"]["decl"] += 1
            ls = lines_src[i]
            cm = ""
            k = ls.find("//")
            if k >= 0:
                cm = ls[k:]
            else:
                m2 = re.search(r"\(\*(.*?)\*\)", ls)
                if m2:
                    cm = m2.group(1)
            ok = bool(CJK.search(cm)) and bool(LAT.search(cm))
            if ok:
                rep["r5"]["both"] += 1
            else:
                rep["r5"]["miss"].append("%s:%d" % (name, i + 1))

    # R6 CASE 是否带 ELSE
    if re.search(r"^\s*CASE\b", code, re.M | re.I):
        rep["r6"]["fsm"].append(name)
        for m in re.finditer(r"^\s*CASE\b.*?^\s*END_CASE\b", code, re.S | re.M | re.I):
            seg = m.group(0)
            s = code.count("\n", 0, m.start()) + 1
            if not re.search(r"^\s*ELSE\s*$", seg, re.M | re.I):
                rep["r6"]["no_else"].append("%s:%d" % (name, s))

    # R7 TON / R_TRIG 实例调用是否顶层无条件刷新
    insts = set()
    for (s, e, blk) in blocks(code, VAR_KW):
        for i in range(s, e - 1):
            m = re.search(r"^\s*([A-Za-z_]\w*)\s*:\s*(TON|TOF|TP|R_TRIG|F_TRIG|CTU|CTD)\b",
                          lines_code[i], re.I)
            if m:
                insts.add(m.group(1))
    for inst in sorted(insts):
        for i, lc in enumerate(lines_code, 1):
            m = re.match(r"^([ \t]*)(%s)\s*\(" % re.escape(inst), lc, re.I)
            if m:
                rep["r7"]["inst"] += 1
                if m.group(1):
                    rep["r7"]["bad"].append("%s:%d %s(indent=%d)" % (name, i, inst, len(m.group(1))))

    # R10 构造函数式转换
    for i, lc in enumerate(lines_code, 1):
        m = re.search(r"\b(LREAL|DWORD|UINT|UDINT|DINT|SINT|USINT|WORD|BYTE|INT|REAL|BOOL|TIME|LTIME|STRING|LINT|ULINT)\s*\(", lc)
        if m:
            # 排除函数/类型声明行与 FB 调用
            rep["r10"].append("%s:%d %s" % (name, i, lc.strip()[:70]))

    # R11 VAR 声明分号
    for (s, e, _blk) in blocks(code, VAR_KW):
        for i in range(s, e - 1):
            lc = lines_code[i].strip()
            if not lc or lc.startswith("END_VAR"):
                continue
            if not lc.endswith(";"):
                rep["r11"].append("%s:%d %s" % (name, i + 1, lc[:60]))

    # R14 PROPERTY
    if re.search(r"\bPROPERTY\b", code, re.I):
        rep["r14"].append(name)

    # 占位符
    for i, ln in enumerate(lines_src, 1):
        st = ln.strip()
        if re.search(r"//\s*(略|同上)", st) or re.search(r"\bTODO\b", ln) or re.fullmatch(r"\.\.\.", st):
            rep["ph"].append("%s:%d %s" % (name, i, st[:60]))

print(json.dumps(rep, ensure_ascii=False, indent=1))
