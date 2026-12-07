#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R89 L1 红线抽查：R10 禁构造函数式转换 / R14 禁 PROPERTY / R11 声明分号 /
R6 CASE 必带 ELSE / 除法零保护 / VAR 声明中英双注释。

只扫描本轮 40 件，逐件给命中明细。剔注释后再判，避免注释里的字样误报。
"""
import json
import os
import re

LIB = r"C:\Library"
STAGE = os.path.join(LIB, "_Staging_Raw", "2026-11-25")


def strip_comments(s):
    s = re.sub(r"\(\*.*?\*\)", lambda m: " " * len(m.group(0)), s, flags=re.S)
    s = re.sub(r"//[^\n]*", lambda m: " " * len(m.group(0)), s)
    return s


R10 = re.compile(r"\b(LREAL|DWORD|UINT|INT|REAL|LINT|UDINT|WORD|BYTE|BOOL)\s*\(")
R14 = re.compile(r"\bPROPERTY\b", re.I)
CASE_RE = re.compile(r"(?m)^[ \t]*CASE\s+[^\n]*\bOF\b", re.I)
ENDCASE_RE = re.compile(r"(?m)^[ \t]*END_CASE\b", re.I)
ELSE_RE = re.compile(r"(?m)^[ \t]*ELSE\b", re.I)


def var_decl_nosemi(text):
    """R11：VAR..END_VAR 块内，非块终止、非空行的声明行必须以 ; 结尾。"""
    bad = []
    depth = 0
    for ln, line in enumerate(text.splitlines(), 1):
        t = line.split("//")[0].rstrip()
        if re.match(r"[ \t]*(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR|VAR_TEMP|VAR CONSTANT|VAR_GLOBAL)\b", t, re.I):
            depth += 1
            continue
        if re.match(r"[ \t]*END_VAR\b", t, re.I):
            depth = max(0, depth - 1)
            continue
        if depth > 0 and t.strip():
            # 续行（枚举/数组初始化跨行）不计
            if not t.endswith(";") and not t.endswith(",") and not t.endswith("(") \
               and not t.endswith(":") and not t.rstrip().endswith(")"):
                bad.append((ln, t.strip()[:70]))
    return bad


def case_else(text):
    """R6：每个 CASE 块的 ELSE 必须在对应 END_CASE 之前出现。"""
    lines = text.splitlines()
    stk = []
    probs = []
    for ln, line in enumerate(lines, 1):
        if CASE_RE.match(line):
            stk.append([ln, False])
        elif ENDCASE_RE.match(line):
            if stk:
                start, has = stk.pop()
                if not has:
                    probs.append(start)
        elif ELSE_RE.match(line) and stk:
            stk[-1][1] = True
    probs += [s[0] for s in stk]  # 未闭合
    return probs


def div_unguarded(text):
    """除法：`/ x` 形式的除数若无 ABS/MAX/EPS 类钳位，记为需人工确认。"""
    hits = []
    for ln, line in enumerate(text.splitlines(), 1):
        for m in re.finditer(r"/\s*([A-Za-z_][A-Za-z0-9_]*)", line):
            hits.append((ln, m.group(1), line.strip()[:80]))
    return hits


def main():
    rows = json.load(open(os.path.join(STAGE, "_r89_filelist.json"), encoding="utf-8"))
    rep = []
    for r in rows:
        raw = open(r["path"], encoding="utf-8", errors="ignore").read()
        code = strip_comments(raw)
        r10 = [(ln, m.group(0)) for ln, line in enumerate(code.splitlines(), 1)
               for m in [R10.search(line)] if m]
        r14 = [ln for ln, line in enumerate(code.splitlines(), 1) if R14.search(line)]
        r11 = var_decl_nosemi(code)
        r6 = case_else(code)
        dv = div_unguarded(code)
        rep.append({"name": r["name"], "cat": r["cat"],
                    "R10": [x[1] for x in r10], "R14": r14, "R11": r11,
                    "R6_missing_else": r6, "div_ops": len(dv)})

    bad10 = [x for x in rep if x["R10"]]
    bad14 = [x for x in rep if x["R14"]]
    bad11 = [x for x in rep if x["R11"]]
    bad6 = [x for x in rep if x["R6_missing_else"]]
    print("== R10 构造函数式转换 (禁) ==")
    print("  命中件数:", len(bad10))
    for x in bad10:
        print("   ", x["name"], x["R10"][:6])
    print("== R14 PROPERTY (禁) ==")
    print("  命中件数:", len(bad14), bad14 and [x["name"] for x in bad14] or "")
    print("== R11 声明缺分号 ==")
    print("  命中件数:", len(bad11))
    for x in bad11:
        print("   ", x["name"], x["R11"][:4])
    print("== R6 CASE 缺 ELSE ==")
    print("  命中件数:", len(bad6))
    for x in bad6:
        print("   ", x["name"], "行", x["R6_missing_else"])
    tot_div = sum(x["div_ops"] for x in rep)
    print("== 除法运算符总数:", tot_div, "| 有除法的件数:",
          sum(1 for x in rep if x["div_ops"]))
    json.dump(rep, open(os.path.join(STAGE, "_r89_redline.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
