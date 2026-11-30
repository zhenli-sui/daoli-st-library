#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""R90 红线 R18~R23 静态抽查（只读，不跑编译器）。

R18 FOR..DOWNTO 计数（剥注释后，只统计真实代码）
R19 非有限闸是否闸断实值通路：xValid:=FALSE 分支内是否同时改写了浮点输出
R20 同一输出变量在多个 CASE 分支重复赋值
R21 斜率/积分类是否把周期时间作为 VAR_INPUT 入参
R22 量纲一致性：加减两侧操作数单位是否冲突（按声明尾注释 [unit] 解析）
R23 状态机单点映射 / 快照变量更新位置（eState 赋值次数）
"""
import json
import os
import re

D = r"C:\Library\DL_Process"
STAGE = r"C:\Library\_Staging_Raw\2026-11-25"
names = [l for l in open(os.path.join(STAGE, "_r90_files.txt")).read().split("\n") if l]


def strip_comments(s):
    s = re.sub(r"\(\*.*?\*\)", " ", s, flags=re.S)
    s = re.sub(r"//[^\n]*", "", s)
    return s


def code_and_comment_lines(txt):
    """返回 (剥注释后的代码, 原文本行表)，行号对齐。"""
    out = []
    depth = 0
    for ln in txt.split("\n"):
        s, i, keep = ln, 0, []
        while i < len(s):
            if s[i:i + 2] == "(*":
                depth += 1; i += 2; keep.append(" "); continue
            if s[i:i + 2] == "*)" and depth:
                depth -= 1; i += 2; keep.append(" "); continue
            if depth:
                i += 1; continue
            if s[i:i + 2] == "//":
                break
            keep.append(s[i]); i += 1
        out.append("".join(keep))
    return out


UNIT = re.compile(r"\[([^\]]{1,18})\]")


def var_units(txt):
    """声明行尾注释 [unit] → 变量单位表。"""
    u = {}
    for ln in txt.split("\n"):
        m = re.match(r"\s*([A-Za-z_]\w*)\s*:\s*[A-Za-z_]\w*[^;]*;", ln)
        if m:
            mu = UNIT.search(ln)
            if mu:
                u[m.group(1)] = mu.group(1).strip()
    return u


def case_branches(code_lines):
    """粗解析 CASE：返回 [(label, [赋值目标...])]。"""
    res, cur, stack = [], None, 0
    for ln in code_lines:
        up = ln.upper()
        if re.search(r"\bCASE\b", up):
            stack += 1
        if stack > 0:
            m = re.match(r"\s*([A-Za-z0-9_#\s,\.\-]+)\s*:\s*$", ln)
            if m and not re.search(r"\bCASE\b", up):
                if cur:
                    res.append(cur)
                cur = (m.group(1).strip(), [])
            if cur:
                for t in re.findall(r"([A-Za-z_]\w*)\s*:=", ln):
                    cur[1].append(t)
        if re.search(r"\bEND_CASE\b", up) and stack:
            stack -= 1
            if cur:
                res.append(cur); cur = None
    if cur:
        res.append(cur)
    return res


rows = []
for n in names:
    p = os.path.join(D, n + ".st")
    txt = open(p, encoding="utf-8", errors="ignore").read()
    cl = code_and_comment_lines(txt)
    code = "\n".join(cl)
    units = var_units(txt)
    r = {"name": n}

    # R18
    r["r18_down"] = len(re.findall(r"\bDOWNTO\b", code, re.I))
    r["r18_comment_only"] = (r["r18_down"] == 0
                             and len(re.findall(r"\bDOWNTO\b", txt, re.I)) > 0)
    # R21
    inp = re.search(r"VAR_INPUT(.*?)END_VAR", txt, re.S)
    r["r21_cycle_in"] = []
    if inp:
        for m in re.finditer(r"^\s*(tCycle\w*|tSample\w*|tPeriod\w*|tScan\w*|fDt|tDt|fCycleS|fCycle\w*)\s*:",
                             inp.group(1), re.M):
            r["r21_cycle_in"].append(m.group(1))
    # R23 单点映射
    r["r23_state_assigns"] = len(re.findall(r"\beState\s*:=", code))
    # R19 非有限闸
    has_nf = "DL_BIG" in txt
    r["r19_has_guard"] = has_nf
    # 找 xValid := FALSE 所在块（IF 起止用缩进+END_IF 粗匹配）
    idx = [i for i, l in enumerate(cl) if re.search(r"x\w*Valid\w*\s*:=\s*FALSE", l, re.I)]
    fix = []
    for i in idx:
        # 向上找最近的 IF ... THEN
        j = i
        while j >= 0 and not re.search(r"\bTHEN\b", cl[j], re.I):
            j -= 1
        # 向下找到对应 END_IF（同层粗匹配）
        k, depth = j, 0
        if j >= 0:
            for k in range(j, min(len(cl), j + 40)):
                if re.search(r"\bIF\b", cl[k], re.I):
                    depth += 1
                if re.search(r"\bEND_IF\b", cl[k], re.I):
                    depth -= 1
                    if depth == 0:
                        break
        blk = "\n".join(cl[j:k + 1]) if j >= 0 else ""
        floats = re.findall(r"([A-Za-z_]\w*)\s*:=\s*[^;]*", blk)
        floatout = [v for v in floats if v.startswith("f") or v.startswith("_f")]
        fix.append({"line": i + 1, "block_outputs": sorted(set(floatout))})
    r["r19_invalid_branches"] = fix
    r["r19_only_flag"] = [b for b in fix if not b["block_outputs"]]

    # R20 CASE 分支重复赋值
    br = case_branches(cl)
    seen = {}
    for lab, tgts in br:
        for t in set(tgts):
            seen.setdefault(t, []).append(lab)
    outvars = set()
    mo = re.search(r"VAR_OUTPUT(.*?)END_VAR", txt, re.S)
    if mo:
        for m in re.finditer(r"^\s*([A-Za-z_]\w*)\s*:", mo.group(1), re.M):
            outvars.add(m.group(1))
    r["r20_dupe_outputs"] = {k: v for k, v in seen.items() if len(v) > 1 and k in outvars}
    r["r20_dupe_any"] = {k: v for k, v in seen.items() if len(v) > 1}

    # R22 加减两侧单位冲突（v2 修正两处假阳性）：
    #   a) A + B / C 中 / 的优先级高于 +，不是 A+B，须跳过；
    #   b) °C + K 的 K 偏移常数（T_K = T_C + 273.15）是合法换算惯用法，须跳过。
    bad = []
    for i, ln in enumerate(cl):
        for m in re.finditer(r"([A-Za-z_]\w*)\s*([+\-])\s*([A-Za-z_]\w*)\s*([/*]?)", ln):
            a, b, post = m.group(1), m.group(3), m.group(4)
            if post:
                continue
            ua, ub = units.get(a), units.get(b)
            if not (ua and ub) or ua.replace(" ", "") == ub.replace(" ", ""):
                continue
            if {ua, ub} in ({"°C", "K"}, {"C", "K"}) and re.search(r"(K0|273)", ln):
                continue
            bad.append({"line": i + 1, "expr": m.group(0), "units": [ua, ub]})
    r["r22_mismatch"] = bad
    rows.append(r)

with open(os.path.join(STAGE, "_r90_redline.json"), "w", encoding="utf-8") as f:
    json.dump(rows, f, ensure_ascii=False, indent=1)

print("件数", len(rows))
print("\nR18 真实 DOWNTO 合计:", sum(r["r18_down"] for r in rows),
      "| 仅注释提及:", [r["name"] for r in rows if r["r18_comment_only"]])
print("R21 周期时间入参:", [(r["name"], r["r21_cycle_in"]) for r in rows if r["r21_cycle_in"]] or "无")
print("R22 量纲冲突:", [(r["name"], r["r22_mismatch"][:2]) for r in rows if r["r22_mismatch"]] or "无")
print("R23 eState 赋值次数 !=1:", [(r["name"], r["r23_state_assigns"]) for r in rows
                                if r["r23_state_assigns"] not in (0, 1)] or "全部 0 或 1")
print("R19 无闸件:", [r["name"] for r in rows if not r["r19_has_guard"]] or "全部有 DL_BIG 闸")
print("R19 只置标志不改输出:", [(r["name"], r["r19_only_flag"]) for r in rows if r["r19_only_flag"]] or "无")
print("R20 重复赋值(输出):", [(r["name"], list(r["r20_dupe_outputs"])) for r in rows
                            if r["r20_dupe_outputs"]] or "无")
