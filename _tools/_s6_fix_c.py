#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""S6 R97 缺陷C 修复：在普通 VAR 块 END_VAR 前插入缺失的 IEC 实例声明。
严格纯插入：不改任何已有行，newline='' 保持 CRLF。
"""
import re
import sys
import io

CALL = re.compile(r"\b([A-Za-z_]\w*)\s*\(\s*(IN|CLK|CU|CD|RESET|SET|PV|PT)\s*:=")


def strip_line(s, in_blk):
    out, i = [], 0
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


def analyze(path):
    with io.open(path, "r", encoding="utf-8", errors="ignore", newline="") as f:
        raw = f.read()
    lines = raw.split("\r\n") if "\r\n" in raw else raw.split("\n")
    crlf = "\r\n" in raw

    fb_decl = set()
    body = []
    in_blk = False
    inmethod = 0
    state = "header"
    var_blocks = []   # (start_idx, end_idx) FB 级普通 VAR 块（0-based，end 指向 END_VAR 行）
    cur_start = None

    for i, s in enumerate(lines):
        code, in_blk = strip_line(s, in_blk)
        t = code.strip()
        if not t:
            continue
        if re.match(r"^(METHOD|PROPERTY)\b", t, re.I):
            inmethod += 1
            state = "body"
            continue
        if re.match(r"^END_(METHOD|PROPERTY)\b", t, re.I):
            inmethod = max(0, inmethod - 1)
            continue
        if re.match(r"^END_(FUNCTION_BLOCK|PROGRAM|FUNCTION)\b", t, re.I):
            inmethod = 0
            state = "end"
            continue
        m = re.match(r"^(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR_STAT|VAR_GLOBAL|VAR)\b", t, re.I)
        if m:
            if inmethod == 0 and m.group(1).upper() == "VAR":
                cur_start = i
            state = "invar"
            continue
        if re.match(r"^END_VAR\b", t, re.I):
            if inmethod == 0 and cur_start is not None:
                var_blocks.append((cur_start, i))
                cur_start = None
            state = "body"
            continue
        if state == "invar":
            seg = t.rstrip(";")
            if ":" in seg:
                left, right = seg.split(":", 1)
                if inmethod == 0:
                    for nm in left.split(","):
                        nm = nm.strip()
                        if re.match(r"^[A-Za-z_]\w*$", nm):
                            fb_decl.add(nm)
            continue
        if inmethod == 0:
            body.append((i, code))

    # 实例调用
    used = {}
    for i, code in body:
        for m in CALL.finditer(code):
            used.setdefault(m.group(1), []).append((i, m.group(2)))

    missing = []
    for nm, args in used.items():
        if nm in fb_decl:
            continue
        keys = {a.upper() for _i, a in args}
        if "CLK" in keys:
            ty = "R_TRIG"
        elif "CU" in keys or "RESET" in keys or "PV" in keys:
            ty = "CTU"
        elif "IN" in keys and "PT" in keys:
            ty = "TON"
        elif "IN" in keys:
            ty = "TON"
        else:
            ty = None
        missing.append({"name": nm, "type": ty, "first_use": min(i for i, _ in args) + 1})

    return {"path": path, "lines": lines, "crlf": crlf, "missing": missing, "var_blocks": var_blocks}


COMMENT = {
    "TON": "延时定时器实例 / on-delay timer instance",
    "TOF": "断开延时定时器实例 / off-delay timer instance",
    "TP": "脉冲定时器实例 / pulse timer instance",
    "R_TRIG": "上升沿触发器实例 / rising-edge trigger instance",
    "F_TRIG": "下降沿触发器实例 / falling-edge trigger instance",
    "CTU": "加计数器实例 / up counter instance",
}


def patch(path, dry=False):
    a = analyze(path)
    miss = a["missing"]
    if not miss:
        return "SKIP(no missing)"
    bad = [m["name"] for m in miss if not m["type"]]
    if bad:
        return "ABORT 无法判定类型: %s" % bad
    if not a["var_blocks"]:
        return "ABORT 未找到 FB 级普通 VAR 块"
    # 取最后一个 FB 级普通 VAR 块（声明区末尾的那一个）
    _s, end = a["var_blocks"][-1]
    lines = list(a["lines"])
    ins = []
    for m in sorted(miss, key=lambda x: x["first_use"]):
        ins.append("    %s : %s;   // %s" % (m["name"], m["type"], COMMENT[m["type"]]))
    nl = "\r\n" if a["crlf"] else "\n"
    new = lines[:end] + ins + lines[end:]
    if not dry:
        with io.open(path, "w", encoding="utf-8", newline="") as f:
            f.write(nl.join(new))
    return "PATCH@%d +%d : %s" % (end + 1, len(ins), ", ".join(
        "%s : %s" % (m["name"], m["type"]) for m in sorted(miss, key=lambda x: x["first_use"])))


if __name__ == "__main__":
    dry = "--dry" in sys.argv
    files = [x for x in sys.argv[1:] if not x.startswith("--")]
    for p in files:
        print("%-44s %s" % (p.split("\\")[-1], patch(p, dry)))
