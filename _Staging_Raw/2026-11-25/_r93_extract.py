# -*- coding: utf-8 -*-
"""R93 extraction: FisoThemes TwinCAT libraries (MIT). Parse TcPOU/TcDUT, dedup, emit candidate JSON."""
import os, re, json, hashlib, sys, html

LIB = r"C:\Library"
STG = os.path.join(LIB, "_Staging_Raw", "2026-11-25")
ROOT = os.environ.get("R93_ROOT", r"C:\Users\Administrator\AppData\Local\Temp\1\r93")

REPOS = {
    "fisothemes/FisoThemes-Common-Library-for-TwinCAT": "fisothemes_FisoThemes-Common-Library-for-TwinCAT",
    "fisothemes/FisoThemes-Error-Library-for-TwinCAT": "fisothemes_FisoThemes-Error-Library-for-TwinCAT",
    "fisothemes/FisoThemes-Standard-Library-for-TwinCAT": "fisothemes_FisoThemes-Standard-Library-for-TwinCAT",
    "fisothemes/FisoThemes-Time-Library-for-TwinCAT": "fisothemes_FisoThemes-Time-Library-for-TwinCAT",
}

COMMIT = {  # filled by caller via api, placeholder here
    "fisothemes/FisoThemes-Common-Library-for-TwinCAT": "HEAD",
    "fisothemes/FisoThemes-Error-Library-for-TwinCAT": "HEAD",
    "fisothemes/FisoThemes-Standard-Library-for-TwinCAT": "HEAD",
    "fisothemes/FisoThemes-Time-Library-for-TwinCAT": "HEAD",
}

def cdata(s):
    return html.unescape(s)

def parse_tc(text):
    """Return (pou_name, kind, decl, body) from a TcPlcObject XML."""
    m = re.search(r'<(POU|DUT|GVL|Method)\s+Name="([^"]+)"', text)
    xname = m.group(2) if m else None
    decl = ""
    md = re.search(r"<Declaration><!\[CDATA\[(.*?)\]\]></Declaration>", text, re.S)
    if md:
        decl = cdata(md.group(1))
    elif re.search(r"<Declaration>", text):
        md = re.search(r"<Declaration>(.*?)</Declaration>", text, re.S)
        if md:
            decl = cdata(md.group(1))
    body = ""
    mb = re.search(r"<ST><!\[CDATA\[(.*?)\]\]></ST>", text, re.S)
    if mb:
        body = cdata(mb.group(1))
    elif re.search(r"<Implementation>", text):
        body = cdata(re.sub(r"<[^>]+>", "", text))
    # kind + name from declaration
    km = re.search(r"^\s*(FUNCTION_BLOCK|FUNCTION|INTERFACE|TYPE|PROGRAM)\b", decl, re.I | re.M)
    kind = "OTHER"
    if km:
        k = km.group(1).upper()
        kind = {"FUNCTION_BLOCK": "FB", "FUNCTION": "FC", "TYPE": "TYPE",
                "INTERFACE": "IF", "PROGRAM": "PRG"}[k]
    name = xname
    if kind == "FC":
        nm = re.search(r"FUNCTION\s+([A-Za-z_]\w*)", decl, re.I)
        if nm:
            name = nm.group(1)
    if kind == "TYPE":
        nm = re.search(r"TYPE\s+([A-Za-z_]\w*)", decl, re.I)
        if nm:
            name = nm.group(1)
    return name, kind, decl, body

VARBLOCK = re.compile(r"VAR_(INPUT|OUTPUT|IN_OUT|)\b(.*?)END_VAR", re.I | re.S)
VARDECL = re.compile(r"^\s*([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*:\s*([^;:=]+?)\s*(?::=|;|$)", re.M)

def vars_of(decl):
    ins, outs, inouts = [], [], []
    for m in VARBLOCK.finditer(decl):
        scope = (m.group(1) or "").upper()
        body = m.group(2)
        for d in VARDECL.finditer(body):
            names = [x.strip() for x in d.group(1).split(",")]
            typ = d.group(2).strip()
            for n in names:
                e = "%s:%s" % (n, typ)
                if scope == "INPUT": ins.append(e)
                elif scope == "OUTPUT": outs.append(e)
                elif scope == "IN_OUT": inouts.append(e)
    return ins, outs, inouts

def norm_base(n):
    b = n.lower()
    b = re.sub(r"^(fb_|fc_|i_|st_|e_|tc_|mc_|smc_|dl_|f_|p_)", "", b)
    return b

def fp_of(name, inputs):
    base = norm_base(name)
    types = sorted(i.split(":", 1)[1].lower() for i in inputs)
    return hashlib.sha1((base + "|" + ",".join(types)).encode()).hexdigest()[:16]

def load_registry():
    d = json.load(open(os.path.join(LIB, "INDEX_REGISTRY.json"), encoding="utf-8"))
    names, norm = set(), set()
    for c in d["components"]:
        n = c["name"].lower()
        names.add(n)
        norm.add(re.sub(r"^(fb_|fc_|i_|st_|e_|tc_|mc_|smc_|dl_|f_|p_)", "", n).replace("_", ""))
    return names, norm

def load_queue():
    qn, qfp = set(), {}
    p = os.path.join(STG, "candidate_queue.jsonl")
    for line in open(p, encoding="utf-8"):
        line = line.strip()
        if not line: continue
        try: d = json.loads(line)
        except Exception: continue
        qn.add((d.get("name") or "").lower())
        fp = (d.get("dedup") or {}).get("fingerprint_sha1")
        if fp: qfp[fp] = d.get("name")
    return qn, qfp

def load_fp():
    p = os.path.join(LIB, "_Staging_Raw", "_dedup_fingerprints.json")
    if os.path.exists(p):
        return json.load(open(p, encoding="utf-8"))
    return {}

# ---- platform dialect markers (TwinCAT) ----
DIALECT = [
    (r"__SYSTEM|SysFile|TC_|System\.", "含 TwinCAT 平台方言依赖，clean-room 时需剥离"),
    (r"%[IQM]", "含物理地址直接寻址，移植时需抽象"),
]

def gaps_of(decl, body):
    txt = decl + "\n" + body
    g = []
    # division without guard
    for m in re.finditer(r"([A-Za-z_][\w.\[\]]*)\s*/\s*([A-Za-z_][\w.\[\]]*)", txt):
        rhs = m.group(2)
        if rhs.lower() in ("2", "2.0", "100.0", "1000.0", "10.0"): continue
        if not re.search(r"\bIF\b.*%s\s*(=|<>|<=|>=|<|>)" % re.escape(rhs), txt, re.I | re.S):
            g.append("裸除法 %s/%s 未见除子闸" % (m.group(1), rhs))
            break
    if re.search(r"\bREAL_TO_INT\b|\bTRUNC\b|\bREAL_TO_UDINT\b", txt):
        g.append("浮点转整未见越界钳位")
    if re.search(r"\bWHILE\b", txt):
        g.append("WHILE 循环未见守卫计数")
    if re.search(r"\bCASE\b", txt, re.I) and not re.search(r"\bELSE\b", txt):
        g.append("CASE 无 ELSE 兜底")
    for pat, msg in DIALECT:
        if re.search(pat, txt): g.append(msg)
    if re.search(r"\bARRAY\b\[\*\]|\[\*\]", txt, re.I):
        g.append("以 ARRAY[*] 泛型入参，需校验调用侧上下界")
    if re.search(r"(?i)\bLOWER_BOUND|\bUPPER_BOUND", txt) and not re.search(r"(?i)IF\b", txt):
        g.append("仅取界不校验界，空数组/单元素边界未防御")
    if not g:
        g.append("纯函数无状态，未见防御缺口；增量价值点为参数域语义")
    return g[:4]

def category_of(name, decl, body):
    t = (name + " " + decl[:1500]).lower()
    if re.search(r"axis|motion|servo|cam|jog|homing|drive|position", t): return "DL_Motion"
    if re.search(r"valve|pump|vfd|motor|sensor|heater|actuator|cylinder|clamp", t): return "DL_Device"
    if re.search(r"batch|pack|pallet|conveyor|bottle|cip|recipe|sequence|state", t): return "DL_Process"
    if re.search(r"pid|filter|control|observer|kalman|fft|ramp|limit|alarm", t): return "DL_Algo"
    if re.search(r"array|bound|string|time|date|convert|math|sqrt|stat|byte|word|bit", t): return "DL_MathData"
    return "DL_Base"

def main():
    names, norm = load_registry()
    qn, qfp = load_queue()
    fpstore = load_fp()
    out, rejected = [], []
    seen_fp = {}
    for full, dirn in REPOS.items():
        base = os.path.join(ROOT, dirn)
        for dirpath, _, files in os.walk(base):
            for fn in files:
                if not fn.lower().endswith((".tcpou", ".tcdut")): continue
                path = os.path.join(dirpath, fn)
                rel = os.path.relpath(path, base)
                rel = re.sub(r"^[^/]+-HEAD/", "", rel)
                try:
                    txt = open(path, encoding="utf-8-sig", errors="replace").read()
                except Exception:
                    continue
                name, kind, decl, body = parse_tc(txt)
                if not name or kind in ("OTHER",):
                    rejected.append({"repo": full, "file": rel, "why": "no-parse", "name": name})
                    continue
                ins, outs, inouts = vars_of(decl)
                sig_inputs = ins + inouts
                low = name.lower()
                hits = []
                if low in names: hits.append("registry-name-exact")
                if norm_base(name).replace("_", "") in norm: hits.append("registry-name-normalized")
                if low in qn: hits.append("queue-name-dup")
                f = fp_of(name, sig_inputs)
                if f in fpstore: hits.append("fp-store:" + str(fpstore[f]))
                if f in qfp: hits.append("fp-queue:" + str(qfp[f]))
                if f in seen_fp: hits.append("fp-intra:" + seen_fp[f])
                if hits:
                    rejected.append({"repo": full, "file": rel, "name": name, "why": hits})
                    continue
                seen_fp[f] = name
                loc = decl.count("\n") + body.count("\n") + 2
                out.append({
                    "name": name, "kind": kind, "repo": full, "file": rel,
                    "category": category_of(name, decl, body),
                    "loc": loc, "inputs": ins, "outputs": outs, "inouts": inouts,
                    "fp": f, "gaps": gaps_of(decl, body),
                    "decl_head": decl.strip().split("\n")[0][:160],
                    "body_head": body.strip().split("\n")[0][:120] if body.strip() else "",
                })
    json.dump(out, open(os.path.join(STG, "_r93_pool.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
    json.dump(rejected, open(os.path.join(STG, "_r93_rejected.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
    print("CANDIDATES:", len(out), "REJECTED:", len(rejected))
    from collections import Counter
    print("by repo:", dict(Counter(c["repo"].split("/")[1] for c in out)))
    print("by kind:", dict(Counter(c["kind"] for c in out)))
    print("reject why:", dict(Counter(str(r["why"]) for r in rejected).most_common(8)))

if __name__ == "__main__":
    main()
