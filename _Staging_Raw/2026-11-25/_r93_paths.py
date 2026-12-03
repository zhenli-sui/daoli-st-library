#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R93 返修复裁：静态路径枚举器（不改源文件，只读）。
输出：每件的 IF/CASE 嵌套深度配平、按出现顺序的全部赋值点（含深度与所属段），
     以及针对 M1/M2/M3/M4 的定点事实抽取。
"""
import io
import re
import sys

KW_OPEN = [
    ("IF", re.compile(r"^\s*IF\b.*\bTHEN\s*$", re.I)),
    ("CASE", re.compile(r"^\s*CASE\b.*\bOF\s*$", re.I)),
    ("FOR", re.compile(r"^\s*FOR\b", re.I)),
    ("WHILE", re.compile(r"^\s*WHILE\b", re.I)),
    ("REPEAT", re.compile(r"^\s*REPEAT\b", re.I)),
]
RE_ENDIF = re.compile(r"^\s*END_IF\s*;?", re.I)
RE_ENDCASE = re.compile(r"^\s*END_CASE\s*;?", re.I)
RE_ELSE = re.compile(r"^\s*ELSE\s*$", re.I)
RE_ELSIF = re.compile(r"^\s*ELSIF\b", re.I)
RE_ASSIGN = re.compile(r"^\s*([A-Za-z_][A-Za-z0-9_]*)\s*:=\s*(.+?);")


def strip_comment(line):
    """去掉行尾 // 注释（本库注释内不含 // 字面量）"""
    i = line.find("//")
    return line[:i] if i >= 0 else line


def analyze(path, sect_pat=None):
    lines = io.open(path, encoding="utf-8", errors="ignore").read().splitlines()
    stack, sect = [], ""
    opens = {"IF": 0, "CASE": 0, "FOR": 0, "WHILE": 0, "REPEAT": 0}
    closes = {"END_IF": 0, "END_CASE": 0, "END_FOR": 0, "END_WHILE": 0, "END_REPEAT": 0}
    assigns = []
    for ln, raw in enumerate(lines, 1):
        code = strip_comment(raw)
        s = code.strip()
        # 段标记：形如 // 段N ...
        if raw.strip().startswith("//") and re.search(r"段\s*[0-9]", raw):
            sect = raw.strip()[:46]
        for kw, pat in KW_OPEN:
            if pat.match(code):
                opens[kw] += 1
                stack.append((kw, ln))
                break
        else:
            if RE_ENDIF.match(code):
                closes["END_IF"] += 1
                if stack and stack[-1][0] == "IF":
                    stack.pop()
            elif RE_ENDCASE.match(code):
                closes["END_CASE"] += 1
                if stack and stack[-1][0] == "CASE":
                    stack.pop()
        m = RE_ASSIGN.match(code)
        if m:
            assigns.append({"line": ln, "var": m.group(1), "rhs": m.group(2).strip(),
                            "depth": len(stack), "stack": [k for k, _ in stack],
                            "sect": sect})
    return {"path": path, "lines": lines, "opens": opens, "closes": closes,
            "residual": stack, "assigns": assigns, "sects": sect}


def show(a, var, title):
    print("\n--- %s: %s ---" % (title, var))
    for r in a["assigns"]:
        if r["var"] == var:
            print("  L%-4d d=%d [%s] %s := %s   | %s" % (
                r["line"], r["depth"], "+".join(r["stack"]) or "-",
                var, r["rhs"][:44], r["sect"]))


def main():
    for path, title in (
        (r"C:\Library\DL_Motion\FB_DL_GantryCraneAnchoringSeq.st", "GCA"),
        (r"C:\Library\DL_Device\FB_DL_CrahGroupEconomizerSeq.st", "CGE"),
    ):
        a = analyze(path)
        print("\n" + "=" * 88)
        print("%s  %s" % (title, path))
        print("opens:", a["opens"], " closes:", a["closes"], " residual_stack:", a["residual"])
        for var in ("nCodeLatch", "xClampCmd", "xAnchorCmd", "xPermitTravel",
                    "xPermitFullSpeed", "nFreeUnits", "nMechUnits", "xDamperOpen",
                    "xActive", "xFault"):
            if any(r["var"] == var for r in a["assigns"]):
                show(a, var, title)

    # 定点事实抽取
    print("\n" + "=" * 88)
    g = analyze(r"C:\Library\DL_Motion\FB_DL_GantryCraneAnchoringSeq.st")
    L = g["lines"]
    print("\n[GCA] WIND_WARN 分支全文（M1 复核）")
    for i in range(127, 139):
        print("  L%-4d %s" % (i + 1, L[i]))
    print("\n[GCA] FAULT 分支全文（M2 复核）")
    for i in range(195, 206):
        print("  L%-4d %s" % (i + 1, L[i]))
    print("\n[GCA] 段5b 与段6（M3 复核）")
    for i in range(234, 255):
        print("  L%-4d %s" % (i + 1, L[i]))

    c = analyze(r"C:\Library\DL_Device\FB_DL_CrahGroupEconomizerSeq.st")
    L2 = c["lines"]
    print("\n[CGE] 段7 使能门 + 段8（M4 复核，注意段8 在段7 之后）")
    for i in range(217, 267):
        print("  L%-4d %s" % (i + 1, L2[i]))


if __name__ == "__main__":
    main()
