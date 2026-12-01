# -*- coding: utf-8 -*-
"""R104 收尾：全量结构机检 + 红线抽检 + 实测行数清单生成。"""
import re, os, json, sys

BASE = r"C:\Library"
STAGE = os.path.join(BASE, "_Staging_Raw", "2026-12-01")
TARGETS = os.path.join(STAGE, "R104_TARGETS.json")
MANIFEST = os.path.join(STAGE, "R104_BUILD_MANIFEST.json")

BAN = ["PROPERTY", "END_PROPERTY", "DOWNTO", "LOWER_BOUND", "UPPER_BOUND"]
FULLWIDTH = ["（", "）", "；", "，", "：", "％"]


def strip_comments(s):
    out = []
    i, n, depth = 0, len(s), 0
    while i < n:
        if depth == 0 and s.startswith("(*", i):
            depth = 1; out.append(" "); i += 2; continue
        if depth > 0:
            if s.startswith("*)", i):
                depth = 0; i += 2; continue
            out.append("\n" if s[i] == "\n" else " "); i += 1; continue
        if depth == 0 and s.startswith("//", i):
            while i < n and s[i] != "\n":
                out.append(" "); i += 1
            continue
        out.append(s[i]); i += 1
    return "".join(out)


def cw(t, w):
    return len(re.findall(r"\b" + w + r"\b", t))


targets = json.load(open(TARGETS, encoding="utf-8"))["items"]
files = []
report = []
total_lines = 0
missing = []

for it in targets:
    p = os.path.join(BASE, it["cat"], it["name"] + ".st")
    if not os.path.isfile(p):
        missing.append(p)
        continue
    src = open(p, encoding="utf-8").read()
    nl = src.count("\n") + (0 if src.endswith("\n") else 1)
    total_lines += nl
    code = strip_comments(src)
    bad = []

    for w in BAN:
        c = cw(code, w)
        if c:
            bad.append("BAN:%s=%d" % (w, c))
    for w in FULLWIDTH:
        if w in code:
            bad.append("FULLWIDTH:%s" % w)

    nfb, nefb = cw(code, "FUNCTION_BLOCK"), cw(code, "END_FUNCTION_BLOCK")
    nf = len(re.findall(r"^\s*FUNCTION\s+FC_\w+\s*:", code, re.M))
    nef = cw(code, "END_FUNCTION")
    if nfb != nefb:
        bad.append("FB_UNBAL %d/%d" % (nfb, nefb))
    if nf != nef:
        bad.append("FC_UNBAL %d/%d" % (nf, nef))
    for kw, endk in (("CASE", "END_CASE"), ("IF", "END_IF"), ("FOR", "END_FOR"), ("WHILE", "END_WHILE")):
        a, b = cw(code, kw), cw(code, endk)
        if a != b:
            bad.append("%s_UNBAL %d/%d" % (kw, a, b))
    nvar = len(re.findall(
        r"^\s*VAR(_INPUT|_OUTPUT|_IN_OUT|_CONSTANT|_GLOBAL|_TEMP|_ACCESS)?"
        r"(\s+(CONSTANT|RETAIN|NON_RETAIN|PERSISTENT))?\s*$", code, re.M))
    if nvar != cw(code, "END_VAR"):
        bad.append("VAR_UNBAL %d/%d" % (nvar, cw(code, "END_VAR")))
    if code.count("(") != code.count(")"):
        bad.append("PAREN %d/%d" % (code.count("("), code.count(")")))
    # 定界符配平（原文计，不做去注释）
    if src.count("(*") != src.count("*)"):
        bad.append("CMT_OPEN %d/%d" % (src.count("(*"), src.count("*)")))

    for m in re.finditer(r"\bCASE\b", code):
        seg = code[m.start():]
        e = seg.find("END_CASE")
        if e >= 0 and "ELSE" not in seg[:e]:
            bad.append("CASE_NO_ELSE")

    for vm in re.finditer(r"VAR_OUTPUT(.*?)END_VAR", code, re.S):
        for dm in re.finditer(r"^\s*(_\w+)\s*:", vm.group(1), re.M):
            bad.append("OUT_UNDERSCORE:%s" % dm.group(1))

    for cm in re.finditer(r"\b(REAL|LREAL|INT|DINT|UINT|UDINT|WORD|DWORD|SINT)\s*\(", code):
        bad.append("CTOR_CAST:%s@%d" % (cm.group(1), code[:cm.start()].count("\n") + 1))

    # 位移算子首参字面量
    for sm in re.finditer(r"\b(SHL|SHR|ROL|ROR)\s*\(\s*(-?\d)", code):
        bad.append("SHIFT_LITERAL@%d" % (code[:sm.start()].count("\n") + 1))

    # 中间 RETURN（意图先算红线）
    body = code[code.rfind("END_VAR"):] if "END_VAR" in code else code
    for rm in re.finditer(r"^\s*RETURN\s*;", body, re.M):
        bad.append("EARLY_RETURN")

    # R21：内部量实型声明即赋初值（仅 VAR 段）
    for vm in re.finditer(r"^[ \t]*VAR\s*$((?:.|\n)*?)^[ \t]*END_VAR", code, re.M):
        for dm in re.finditer(r"^[ \t]*(_\w+)\s*:\s*\b(LREAL|REAL)\b([^;]*);", vm.group(1), re.M):
            if ":=" not in dm.group(3):
                bad.append("VAR_REAL_NO_INIT:%s" % dm.group(1))

    # 出口统一裁决段存在性（FC 看 bValid/_bOk；FB 看末段故障改安全值）
    tail = "\n".join(code.split("\n")[-70:])
    if it["kind"] == "FB":
        if not re.search(r"IF\s+_bFault\s+THEN", tail) or "ELSE" not in tail:
            bad.append("NO_EXIT_ARBITER")
    else:
        if not re.search(r"\b(bValid|_bOk|_bGood|bOk)\b", code):
            bad.append("NO_EXIT_ARBITER")

    # 非有限闸存在性：NaN 自反 或 Inf 自减 或 幅值上限，三者之一即合规
    nan_pat = re.search(r"\(\s*(\w+)\s*<>\s*\1\s*\)", code)
    inf_pat = re.search(r"\(\s*(\w+)\s*-\s*\1\s*\)\s*<>\s*\(\s*(\w+)\s*-\s*\2\s*\)", code)
    mag_pat = re.search(r"1\.0E\s*30|1\.0e\s*30", src, re.I)
    has_real_in = re.search(r"VAR_INPUT(.*?)END_VAR", code, re.S) and \
        re.search(r"\b(LREAL|REAL)\b", re.search(r"VAR_INPUT(.*?)END_VAR", code, re.S).group(1))
    if has_real_in:
        if not (nan_pat or inf_pat or mag_pat):
            bad.append("NO_NONFINITE_GATE")
        if len(re.findall(r"(\w+)\s*<>\s*\1", code)) < 1:
            bad.append("GATE_MISSING")

    report.append((it["no"], it["name"], it["kind"], it["cat"], nl, bad))
    files.append({
        "no": it["no"], "name": it["name"], "path": p,
        "lines": nl, "kind": it["kind"],
    })

# 行数区间红线（120~280）
lo_hi = [(r[0], r[1], r[4]) for r in report if r[4] < 120 or r[4] > 280]

print("targets=%d written=%d missing=%d total_lines=%d" % (len(targets), len(files), len(missing), total_lines))
if files:
    ls = [f["lines"] for f in files]
    print("min=%d max=%d avg=%.1f" % (min(ls), max(ls), sum(ls) / float(len(ls))))
for p in missing:
    print("MISSING", p)

nb = [r for r in report if r[5]]
print("struct_bad=%d" % len(nb))
for no, name, kind, cat, nl, bad in report:
    if bad:
        print("BAD no=%d %-40s %4d  %s" % (no, name, nl, "; ".join(bad)))

print("linelen_out_of_range=%d" % len(lo_hi))
for no, name, nl in lo_hi:
    print("  RANGE no=%d %-40s %d" % (no, name, nl))

# 族统计
from collections import Counter
fam = Counter()
kindc = Counter()
for it in targets:
    fam[it["family"]] += 1
    kindc[it["kind"]] += 1
print("by_family=%s" % dict(sorted(fam.items())))
print("by_kind=%s" % dict(kindc))

if len(files) == len(targets) and not missing:
    man = {"round": "R104", "written": len(files), "files": files, "total_lines": total_lines}
    with open(MANIFEST, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(man, fh, ensure_ascii=False, indent=1)
    print("MANIFEST_OK %s" % MANIFEST)
else:
    print("MANIFEST_SKIP written=%d/%d" % (len(files), len(targets)))
