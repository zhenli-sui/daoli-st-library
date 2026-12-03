# -*- coding: utf-8 -*-
"""S4 复核：R19_EXIT_FROZEN / R21_NO_SAFE_INIT 真伪判定（只读）"""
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


FAULT_PRED = re.compile(r"uErrId|nErrId|nErrCode|uErrorId|bErr\w*|bFault\w*|NOT\s*_?b?(Fin|Valid|Dom|OutFin)\w*", re.I)
rows = []
for f in files:
    src = io.open(f, encoding="utf-8", errors="replace").read()
    code = strip_c(src); nm = os.path.basename(f)
    ds = decls(code)
    outs_real = [d for d in ds if d[0] == "VAR_OUTPUT" and REAL.search(d[2])]
    # 段4 裁决区：从第一个故障判据 IF 开始到文件尾
    m = re.search(r"(?im)^[ \t]*(IF|ELSIF)\b[^\n]*(" + FAULT_PRED.pattern + ")", code)
    zone = code[m.start():] if m else ""
    pre = code[:m.start()] if m else code
    ok = {}; pref = {}
    for sec, n, t, l, ini in outs_real:
        ok[n] = bool(re.search(r"\b%s\s*:=\s*[-0-9.]" % re.escape(n), zone))
        pref[n] = bool(re.search(r"\b%s\s*:=\s*[-0-9.]" % re.escape(n), pre))
    frozen = [n for n in ok if not ok[n] and not pref[n]]
    held = [d for d in ds if d[0] == "VAR" and d[1].startswith("_")]
    noinit = [(d[1], d[2], d[3]) for d in held if not d[4]]
    rows.append({"name": nm, "outs_real": len(outs_real), "rewrite_ok": sum(ok.values()),
                 "preset_ok": sum(pref.values()), "frozen": frozen,
                 "r21": [{"v": v, "t": t, "l": l, "real": bool(REAL.search(t))} for v, t, l in noinit]})
json.dump(rows, io.open(r"C:\Library\_Staging_Raw\2026-12-01\_l1_r102\r19_recheck.json", "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)

print("=== R19_EXIT_FROZEN 复核 ===")
for r in rows:
    st = "真缺陷" if r["frozen"] else ("出口已改写" if r["rewrite_ok"] else "无实值出口")
    print("%-42s outs=%d 段4改写=%d 闸前预置=%d %s %s" % (r["name"], r["outs_real"], r["rewrite_ok"],
          r["preset_ok"], st, ("FROZEN:" + ",".join(r["frozen"])) if r["frozen"] else ""))
print("\n=== R21 逐变量分类 ===")
tr = fa = 0
for r in rows:
    if not r["r21"]:
        continue
    real = [x for x in r["r21"] if x["real"]]
    other = [x for x in r["r21"] if not x["real"]]
    tr += len(real); fa += len(other)
    print("%-42s REAL无初值=%s | 非REAL=%s" % (r["name"],
          ",".join("%s(%s)@L%d" % (x["v"], x["t"], x["l"]) for x in real) or "-",
          ",".join("%s:%s" % (x["v"], x["t"]) for x in other) or "-"))
print("\nR21 计数: REAL类=%d  非REAL类=%d" % (tr, fa))
