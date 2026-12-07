# -*- coding: utf-8 -*-
"""S4 二次复核 v2：数组元素级出口改写 + R21 读前赋值数据流（只读）"""
import io, os, re, json

p = r"C:\Library\_Staging_Raw\2026-12-01\_r102_files.txt"
files = [l.strip() for l in io.open(p, encoding="utf-8") if l.strip()]


def strip_c(src):
    out = []; i = 0; n = len(src); dep = 0
    while i < n:
        if dep == 0 and src.startswith("(*", i):
            dep = 1; out.append("  "); i += 2; continue
        if dep == 0 and src.startswith("//", i):
            j = src.find("\n", i); j = n if j < 0 else j
            out.append(" " * (j - i)); i = j; continue
        if dep > 0 and src.startswith("*)", i):
            dep = 0; out.append("  "); i += 2; continue
        if dep > 0:
            out.append("\n" if src[i] == "\n" else " "); i += 1; continue
        out.append(src[i]); i += 1
    return "".join(out)


SEC = re.compile(r"(?im)^[ \t]*(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR_STAT|VAR_INST|VAR)\b")
DECL = re.compile(r"^\s*([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*:\s*(.+?)\s*;\s*$", re.S)
REAL = re.compile(r"\b(L?REAL)\b", re.I)


def decls(code):
    res = []; cur = None; buf = []
    for idx, ln in enumerate(code.split("\n"), 1):
        m = SEC.match(ln)
        if m and not re.search(r"END_VAR", ln, re.I):
            cur = m.group(1).upper(); buf = []; continue
        if re.match(r"^\s*END_VAR\b", ln, re.I):
            cur = None; buf = []; continue
        if cur is None or not ln.strip():
            continue
        buf.append((idx, ln)); joined = " ".join(x[1] for x in buf).strip()
        if not joined.endswith(";"):
            continue
        st = buf[0][0]; buf = []
        m2 = DECL.match(joined)
        if not m2:
            continue
        for nm in [x.strip() for x in m2.group(1).split(",")]:
            res.append((cur, nm, m2.group(2).split(":=")[0].strip(), st, ":=" in m2.group(2)))
    return res


FAULT = re.compile(r"uErrId|nErrId|nErrCode|uErrorId|bErr\w*|bFault\w*|NOT\s*_?b?(Fin|Valid|Dom|OutFin)\w*", re.I)
rows = []
for f in files:
    src = io.open(f, encoding="utf-8", errors="replace").read()
    code = strip_c(src); nm = os.path.basename(f)
    ds = decls(code)
    outs_real = [d for d in ds if d[0] == "VAR_OUTPUT" and REAL.search(d[2])]
    m = FAULT.search(code)
    zone = code[m.start():] if m else ""
    # 数组元素级也算： af[i] := 0.0
    def rewritten(n, txt):
        return bool(re.search(r"\b%s\s*(\[[^\]]*\])?\s*:=\s*[-0-9.]" % re.escape(n), txt))
    frozen = [d[1] for d in outs_real if not rewritten(d[1], zone) and not rewritten(d[1], code[:m.start()] if m else "")]
    # R21 数据流：线性扫描，读前是否有过赋值
    held = [d for d in ds if d[0] == "VAR" and d[1].startswith("_") and not d[4]]
    body_start = code.find("\n", code.upper().find("END_VAR"))
    lines = code.split("\n")
    # 找实现体起始行：最后一个顶层 END_VAR 之后
    last_ev = max([i for i, l in enumerate(lines) if re.match(r"^\s*END_VAR\b", l, re.I)] or [0])
    assigned = set(); risky = []
    for d in ds:  # 声明带初值者视为已赋值
        if d[4]:
            assigned.add(d[1])
    for ln in lines[last_ev:]:
        for var in [d[1] for d in held]:
            if var in assigned:
                continue
            # 读：出现但不在 := 左侧
            lhs = re.search(r"\b%s\b\s*(\[[^\]]*\])?\s*:=" % re.escape(var), ln)
            if lhs:
                assigned.add(var); continue
            if re.search(r"\b%s\b" % re.escape(var), ln):
                risky.append(var)
                assigned.add(var)  # 只报首处
        for var in [d[1] for d in held]:
            if re.search(r"\b%s\b\s*(\[[^\]]*\])?\s*:=" % re.escape(var), ln):
                assigned.add(var)
    rows.append({"name": nm, "outs_real": len(outs_real), "frozen": sorted(set(frozen)),
                 "r21_read_before_init": sorted(set(risky)),
                 "r21_total": len(held)})
json.dump(rows, io.open(r"C:\Library\_Staging_Raw\2026-12-01\_l1_r102\r19_recheck2.json", "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
print("=== 出口未改写（考虑数组元素） ===")
for r in rows:
    if r["frozen"]:
        print("%-42s %s" % (r["name"], ",".join(r["frozen"])))
print("\n=== R21: 线性路径上『读前无赋值』的变量（真风险） ===")
n = 0
for r in rows:
    if r["r21_read_before_init"]:
        n += 1
        print("%-42s %s" % (r["name"], ",".join(r["r21_read_before_init"])))
print("命中文件数:", n, "/", len(rows))
