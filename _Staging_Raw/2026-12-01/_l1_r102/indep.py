# -*- coding: utf-8 -*-
"""S4 独立核查：机检查不出的项。只读，不改任何 .st。"""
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
        if src[i] in "'\"":
            q = src[i]; out.append(src[i]); i += 1
            while i < n:
                out.append(src[i])
                if src[i] == q:
                    i += 1; break
                i += 1
            continue
        out.append(src[i]); i += 1
    return "".join(out)


def line_of(s, pos):
    return s[:pos].count("\n") + 1


SEC = re.compile(r"(?im)^[ \t]*(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR_TEMP|VAR_STAT|VAR_INST|VAR_EXTERNAL|VAR_GLOBAL|VAR)\b")
DECL = re.compile(r"^\s*([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*:\s*(.+?)\s*;\s*$", re.S)


def parse_decls(code):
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
        names, typ = m2.group(1), m2.group(2)
        for nm in [x.strip() for x in names.split(",")]:
            res.append((cur, nm, typ.split(":=")[0].strip(), st, ":=" in typ))
    return res


WIDTH = re.compile(u"[（）［］｛｝＝；]")
BANNED = [("PROPERTY", r"\bPROPERTY\b"), ("LOWER_BOUND", r"\bLOWER_BOUND\b"), ("UPPER_BOUND", r"\bUPPER_BOUND\b"),
          ("GVL", r"\bGVL\b"), ("DIRECT_IO", r"%[IQM]"), ("FOR_DOWNTO", r"\bFOR\b[^\n;]*\bDOWNTO\b"),
          ("VAR_EXTERNAL", r"\bVAR_EXTERNAL\b"), ("REFERENCE_TO", r"\bREFERENCE\s+TO\b")]
CLOSE = {"FUNCTION_BLOCK": "END_FUNCTION_BLOCK", "FUNCTION": "END_FUNCTION", "METHOD": "END_METHOD",
         "PROPERTY": "END_PROPERTY", "INTERFACE": "END_INTERFACE", "ACTION": "END_ACTION"}

rows = []
for f in files:
    src = io.open(f, encoding="utf-8", errors="replace").read()
    code = strip_c(src); nm = os.path.basename(f)
    hard = []; note = []
    for tag, pat in BANNED:
        for m in re.finditer(pat, code, re.I):
            hard.append("%s@L%d" % (tag, line_of(code, m.start())))
    for m in WIDTH.finditer(code):
        hard.append("FULLWIDTH@L%d" % line_of(code, m.start()))
    cnt = {}
    for op, cl in CLOSE.items():
        o = len(re.findall(r"(?m)^[ \t]*%s\b" % op, code))
        c = len(re.findall(r"(?m)^[ \t]*%s\b" % cl, code))
        cnt[op] = (o, c)
        if o != c:
            hard.append("CLOSE_%s %d/%d" % (op, o, c))
    decl = parse_decls(code)
    for s, n, t, l, ini in decl:
        if s != "VAR_OUTPUT":
            continue
        if re.search(r"\b%s\s*(?:\[[^\]]*\])?\s*(?:\.[A-Za-z_]\w*)?\s*:=" % re.escape(n), code):
            continue
        near = set(re.findall(r"\b_+%s\b|\b%s_+\b|\b_%s\b" % (re.escape(n), re.escape(n), re.escape(n)), code))
        near = {x for x in near if x != n}
        if near:
            hard.append("OUT_NAME_MISMATCH %s~%s@L%d" % (n, "/".join(sorted(near)[:3]), l))
        else:
            note.append("OUT_NO_ASSIGN %s@L%d" % (n, l))
    ids = set(re.findall(r"\b(_[A-Za-z]\w*)\b", code))
    declared = {n for _, n, _, _, _ in decl}
    for v in sorted(ids - declared):
        hard.append("UNDECLARED %s" % v)
    divs = []
    for m in re.finditer(r"(?<![*/])/\s*([A-Za-z_]\w*|\d+(?:\.\d+)?)", code):
        den = m.group(1)
        if re.match(r"^[\d.]+$", den):
            try:
                if float(den) != 0:
                    continue
            except ValueError:
                pass
        ln = line_of(code, m.start())
        win = code[max(0, m.start() - 900):m.start()]
        ok = bool(re.search(r"%s\s*(<>|>)\s*0|ABS\s*\(\s*%s\s*\)\s*>\s*0" % (re.escape(den), re.escape(den)), win, re.I))
        if not ok:
            divs.append("%s@L%d" % (den, ln))
    if divs:
        note.append("DIV_UNGUARDED " + ",".join(divs[:6]))
    rows.append({"name": nm, "hard": sorted(set(hard)), "note": note,
                 "close": {k: "%d/%d" % v for k, v in cnt.items() if v[0]}, "lines": src.count("\n") + 1})

json.dump(rows, io.open(r"C:\Library\_Staging_Raw\2026-12-01\_l1_r102\indep.json", "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
print("件数", len(rows))
for r in rows:
    if r["hard"]:
        print("HARD", r["name"], r["hard"])
print("--- 软项 ---")
for r in rows:
    if r["note"]:
        print("NOTE", r["name"], " | ".join(r["note"]))
