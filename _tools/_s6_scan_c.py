#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""S6 R97 缺陷C 扫描：FB 主体内 IEC 实例调用缺少 VAR 声明（E048）。
只读扫查，不改文件。
用法: python _s6_scan_c.py <file.st> [...]
"""
import re
import sys

STD = {"TON", "TOF", "TP", "R_TRIG", "F_TRIG", "CTU", "CTD", "CTUD", "SR", "RS"}

DECL_START = re.compile(r"^\s*(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR_STAT|VAR_GLOBAL|VAR)\b", re.I)
POU_START = re.compile(r"^\s*(METHOD|PROPERTY|END_FUNCTION_BLOCK|END_PROGRAM|END_FUNCTION)\b", re.I)


def strip_line(s, in_blk):
    """剥离 // 行注释、(* *) 块注释、'...' 字面量。返回 (clean, in_blk)。"""
    out = []
    i = 0
    while i < len(s):
        if in_blk:
            j = s.find("*)", i)
            if j < 0:
                return "".join(out), True
            i = j + 2
            in_blk = False
            continue
        c = s[i]
        if c == "'":
            j = s.find("'", i + 1)
            i = len(s) if j < 0 else j + 1
            out.append(" ")
            continue
        if s.startswith("(*", i):
            in_blk = True
            i += 2
            continue
        if s.startswith("//", i):
            break
        out.append(c)
        i += 1
    return "".join(out), in_blk


def scan(path):
    with open(path, "r", encoding="utf-8", errors="ignore", newline="") as f:
        raw = f.read()
    lines = raw.replace("\r\n", "\n").replace("\r", "\n").split("\n")

    fb_decl = {}      # name -> (type, lineno)  仅 FB 级作用域
    body = []         # (lineno, code)
    in_blk = False
    state = "header"  # header / invar / body / method
    inmethod = 0
    cur_types = []    # 当前 VAR 块元素类型
    pending = ""

    for ln, s in enumerate(lines, 1):
        code, in_blk = strip_line(s, in_blk)
        t = code.strip()
        if not t:
            continue
        if POU_START.match(t):
            if re.match(r"^\s*METHOD\b", t, re.I) or re.match(r"^\s*PROPERTY\b", t, re.I):
                inmethod += 1
            else:
                inmethod = max(0, inmethod - 1) if re.match(r"^\s*END_METHOD\b", t, re.I) else inmethod
                if re.match(r"^\s*END_FUNCTION_BLOCK\b", t, re.I) or re.match(r"^\s*END_PROGRAM\b", t, re.I) or re.match(r"^\s*END_FUNCTION\b", t, re.I):
                    inmethod = 0
            state = "body"
            continue
        if re.match(r"^\s*END_METHOD\b", t, re.I) or re.match(r"^\s*END_PROPERTY\b", t, re.I):
            inmethod = max(0, inmethod - 1)
            continue
        m = DECL_START.match(t)
        if m and inmethod == 0:
            cur_types = []
            # 同一行带内容的 VAR 块（如 VAR x : INT;）罕见，按多行处理
            rest = t[m.end():].strip()
            if rest and not re.match(r"^VAR_", t, re.I):
                pass
            state = "invar"
            continue
        if DECL_START.match(t) and inmethod > 0:
            state = "invar"
            continue
        if re.match(r"^\s*END_VAR\b", t, re.I):
            state = "body"
            continue
        if state == "invar":
            if inmethod == 0 or True:
                # 声明行: name1, name2 : TYPE := init;
                seg = t.rstrip(";")
                if ":" in seg and not seg.startswith(":"):
                    left, right = seg.split(":", 1)
                    ty = right.split(":=")[0].strip()
                    ty = re.sub(r"\s+", " ", ty)
                    for nm in left.split(","):
                        nm = nm.strip()
                        if re.match(r"^[A-Za-z_]\w*$", nm) and inmethod == 0:
                            fb_decl[nm] = (ty, ln)
            continue
        # body
        if inmethod == 0:
            body.append((ln, code))

    # 主体内实例调用扫查
    calls = []
    for ln, code in body:
        for m in re.finditer(r"([A-Za-z_]\w*)\s*\(", code):
            nm = m.group(1)
            if nm.upper() in ("IF", "FOR", "WHILE", "CASE", "REPEAT", "UNTIL", "LIMIT", "SEL",
                              "MAX", "MIN", "ADD", "SUB", "MUL", "DIV", "MOD", "ABS", "SQRT",
                              "EXPT", "TRUNC", "NOT", "AND", "OR", "XOR", "RETURN", "EXIT",
                              "MUX", "SHL", "SHR", "ROL", "ROR", "GT", "LT", "GE", "LE", "EQ", "NE"):
                continue
            calls.append((ln, nm, code.strip()))

    # 判定哪些是"实例调用"：形如 name(IN := / CLK := / CU := / RESET := / SET := / PT := / PV :=
    inst = []
    for ln, nm, text in calls:
        after = text[text.find(nm + "(") + len(nm) + 1:]
        if re.match(r"\s*(IN|CLK|CU|CD|RESET|SET|PV|PT|S1)\s*:=", after):
            inst.append((ln, nm))

    missing = []
    seen = set()
    for ln, nm in inst:
        if nm in fb_decl:
            continue
        if (nm, ) in seen:
            continue
        seen.add((nm,))
        missing.append((nm, ln))

    # 推类型
    def guess_ty(nm, decl_lines):
        low = nm.lower()
        if low.startswith("ton"):
            return "TON"
        if low.startswith("tof"):
            return "TOF"
        if low.startswith("tp") or low.startswith("tPulse"):
            return "TP"
        if low.startswith("rtrig") or low.startswith("rTrig") or low.startswith("rt") or low.startswith("r_"):
            return "R_TRIG"
        if low.startswith("ftrig") or low.startswith("fTrig") or low.startswith("ft"):
            return "F_TRIG"
        if low.startswith("ctu"):
            return "CTU"
        if low.startswith("ctd"):
            return "CTD"
        # 按调用实参推
        for ln, code in body:
            if re.search(r"\b%s\s*\(" % re.escape(nm), code):
                return None
        return None

    out = []
    for nm, ln in missing:
        ty = guess_ty(nm, body)
        out.append({"name": nm, "first_line": ln, "type": ty})
    return {"file": path, "fb_decl_count": len(fb_decl), "missing": out}


if __name__ == "__main__":
    for p in sys.argv[1:]:
        r = scan(p)
        tag = "OK" if not r["missing"] else "MISS"
        print("%-46s %s decl=%d missing=%d %s" % (
            p.split("\\")[-1], tag, r["fb_decl_count"], len(r["missing"]),
            ", ".join("%s:%s@%d" % (m["name"], m["type"], m["first_line"]) for m in r["missing"])))
