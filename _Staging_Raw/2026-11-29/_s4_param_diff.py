# -*- coding: utf-8 -*-
"""S4 复裁：比对 R97 原样(.bak_r97) vs 现版 的入出参名 + uCause 段位。"""
import io, os, re, json, glob

LIB = r"C:\Library"
SRC = os.path.join(LIB, "_Staging_Raw", "2026-11-29", "_r97_files.txt")
files = [l.strip() for l in io.open(SRC, encoding="utf-8") if l.strip()]


def strip_c(s):
    s = re.sub(r"\(\*.*?\*\)", "", s, flags=re.S)
    return re.sub(r"//[^\n]*", "", s)


def decls(code):
    secs, cur = {}, None
    for ln in code.split("\n"):
        s = ln.strip()
        m = re.match(r"^(VAR(?:_INPUT|_OUTPUT|_IN_OUT|_TEMP|_STAT|_INST)?)\b", s, re.I)
        if m and not s.upper().startswith("END_VAR"):
            cur = m.group(1).upper()
            secs.setdefault(cur, [])
            continue
        if re.match(r"^END_VAR\b", s, re.I):
            cur = None
            continue
        if cur and ":" in s:
            for x in s.split(":")[0].split(","):
                x = x.strip()
                if re.match(r"^[A-Za-z_]\w*$", x):
                    secs[cur].append(x)
    return secs


rows = []
for fp in files:
    base = fp + ".bak_r97"
    if not os.path.exists(base):
        rows.append({"file": os.path.basename(fp)[:-3], "baseline": False})
        continue
    a = decls(strip_c(io.open(base, encoding="utf-8", errors="replace").read()))
    b = decls(strip_c(io.open(fp, encoding="utf-8", errors="replace").read()))
    def uc(d):
        for k, v in d.items():
            if any(x.lower() == "ucause" for x in v):
                return k
        return None
    ia, ib = set(a.get("VAR_INPUT", [])), set(b.get("VAR_INPUT", []))
    oa, ob = set(a.get("VAR_OUTPUT", [])), set(b.get("VAR_OUTPUT", []))
    na, nb = set(a.get("VAR_IN_OUT", [])), set(b.get("VAR_IN_OUT", []))
    rows.append({
        "file": os.path.basename(fp)[:-3], "baseline": True,
        "ucause_before": uc(a), "ucause_after": uc(b),
        "in_add": sorted(ib - ia), "in_del": sorted(ia - ib),
        "out_add": sorted(ob - oa), "out_del": sorted(oa - ob),
        "io_add": sorted(nb - na), "io_del": sorted(na - nb),
        "sections_before": sorted(set(a) - set(b)), "sections_after": sorted(set(b) - set(a)),
    })
print(json.dumps(rows, ensure_ascii=False, indent=1))
