# -*- coding: utf-8 -*-
import io, os, re, json
LIB = r"C:\Library"
SRC = os.path.join(LIB, "_Staging_Raw", "2026-11-29", "_r97_files.txt")
files = [l.strip() for l in io.open(SRC, encoding="utf-8") if l.strip()]


def strip_c(s):
    s = re.sub(r"\(\*.*?\*\)", "", s, flags=re.S)
    s = re.sub(r"//[^\n]*", "", s)
    return s


out = []
for fp in files:
    src = io.open(fp, encoding="utf-8", errors="replace").read()
    code = strip_c(src)
    if not re.search(r"^\s*FUNCTION\s+", code, re.M):
        continue
    name = os.path.basename(fp)[:-3]
    secs = []
    cur = None
    for i, ln in enumerate(code.split("\n"), 1):
        s = ln.strip()
        m = re.match(r"^(VAR(?:_INPUT|_OUTPUT|_IN_OUT|_TEMP|_STAT|_INST)?)\b", s, re.I)
        if m and not s.upper().startswith("END_VAR"):
            cur = m.group(1).upper()
            secs.append({"sec": cur, "line": i, "decls": []})
            continue
        if re.match(r"^END_VAR\b", s, re.I):
            cur = None
            continue
        if cur and ":" in s:
            nm = s.split(":")[0].strip()
            for x in nm.split(","):
                x = x.strip()
                if x:
                    secs[-1]["decls"].append((x, i))
    ucause = [(se["sec"], ln) for se in secs for (nm, ln) in se["decls"] if nm.lower() == "ucause"]
    n_all = len(re.findall(r"\buCause\b\s*:", code, re.I))
    secs_u = sorted({s for s, _ in ucause})
    allnames = {}
    for se in secs:
        for nm, ln in se["decls"]:
            allnames.setdefault(nm.upper(), []).append((se["sec"], ln))
    ucase_dups = {k: v for k, v in allnames.items() if k == "UCAUSE" and len(v) > 1}
    outnames = [nm for se in secs if se["sec"] == "VAR_OUTPUT" for nm, _ in se["decls"]]
    innames = [nm for se in secs if se["sec"] == "VAR_INPUT" for nm, _ in se["decls"]]
    out.append({"file": name, "cat": os.path.basename(os.path.dirname(fp)),
                "ucause_sections": secs_u,
                "ucause_lines": [ln for _, ln in ucause],
                "n_decl": n_all, "ucause_dup": ucase_dups,
                "n_out": len(outnames), "outnames": outnames,
                "innames": innames})
print(json.dumps(out, ensure_ascii=False, indent=1))
