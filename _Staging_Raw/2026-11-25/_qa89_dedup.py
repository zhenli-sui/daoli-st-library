# -*- coding: utf-8 -*-
import os, re, json, hashlib, difflib
LIB = r"C:\Library"
D = os.path.join(LIB, "_Staging_Raw", "2026-11-25")
paths = json.load(open(os.path.join(D, "_qa89_paths.json"), encoding="utf-8"))
reg = json.load(open(os.path.join(LIB, "INDEX_REGISTRY.json"), encoding="utf-8"))["components"]
fdb = json.load(open(os.path.join(LIB, "_Staging_Raw", "_dedup_fingerprints.json"), encoding="utf-8"))

GEN = {"fb", "fc", "dl", "st", "i", "e", "calc", "chk", "seq", "ctrl", "ctl", "mgr", "mon", "monitor",
       "guard", "idx", "index", "rate", "ratio", "value", "level", "time", "param", "data", "cfg",
       "config", "set", "get", "unit", "conv", "convert", "util", "helper", "base", "est", "adj", "new"}
DECL = re.compile(r"^\s*([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*:\s*([^;]+);", re.S)


def norm_type(t):
    t = re.sub(r":=.*$", "", t).strip()
    t = re.sub(r"\[[^\]]*\]", "[]", t)
    return re.sub(r"\s+", "", t).upper()


def analyze(path):
    src = open(path, encoding="utf-8", errors="replace").read()
    name = os.path.splitext(os.path.basename(path))[0]
    body = re.sub(r"\(\*.*?\*\)", "", src, flags=re.S)
    body = re.sub(r"//[^\n]*", "", body)
    kind = "FB" if re.search(r"\bFUNCTION_BLOCK\b", body, re.I) else ("FC" if re.search(r"\bFUNCTION\b", body, re.I) else "OTHER")
    ins, outs, inout, cur = [], [], [], None
    nin, nout = [], []
    for ln in body.split("\n"):
        u = ln.strip()
        if re.match(r"^VAR_INPUT\b", u, re.I):
            cur = ins; pas = nin; continue
        if re.match(r"^VAR_OUTPUT\b", u, re.I):
            cur = outs; pas = nout; continue
        if re.match(r"^VAR_IN_OUT\b", u, re.I):
            cur = inout; pas = []; continue
        if re.match(r"^VAR\b", u, re.I) or re.match(r"^END_VAR\b", u, re.I):
            cur = None; continue
        if cur is None:
            continue
        m = DECL.match(u)
        if not m:
            continue
        typ = norm_type(m.group(2))
        ids = [x.strip() for x in m.group(1).split(",") if x.strip()]
        for x in ids:
            cur.append(typ); pas.append(x)
    sig_src = kind + "|I:" + ",".join(ins) + "|O:" + ",".join(outs) + "|IO:" + ",".join(inout)
    sig = hashlib.sha1(sig_src.encode()).hexdigest()[:16]
    toks = [t.lower() for t in re.findall(r"[A-Z]?[a-z]+|[A-Z]+(?![a-z])", name)]
    toks = [t for t in toks if t not in GEN and len(t) > 2]
    api = hashlib.sha1("|".join(sorted(set(toks))).encode()).hexdigest()[:16]
    return dict(name=name, kind=kind, sig=sig, api=api, ins=ins, outs=outs,
                sm=bool(re.search(r"END_CASE", body, re.I)), in_n=len(ins), out_n=len(outs),
                tokens=sorted(set(toks)), inames=nin, onames=nout,
                file=os.path.relpath(path, LIB).replace("\\", "/"))


recs = [analyze(p) for p in paths.values()]
json.dump(recs, open(os.path.join(D, "_qa89_sigs.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

# ---------- 道 1：名称 ----------
def core(n):
    n = re.sub(r"^DL_", "", n)
    return re.sub(r"^(FB_|FC_|I_|ST_|E_)+", "", n)


regnames = [c["name"] for c in reg]
print("== DAO1 NAME (difflib >= 0.78, exact-name hit separately) ==")
hits1 = []
for r in recs:
    n = r["name"]; c = core(n); cands = []
    for rn in regnames:
        s = max(difflib.SequenceMatcher(None, n, rn).ratio(),
                difflib.SequenceMatcher(None, c, core(rn)).ratio())
        if s >= 0.78:
            cands.append((round(s, 3), rn))
    cands.sort(reverse=True)
    if cands:
        hits1.append((n, cands[:4]))
        print("  ", n, "->", cands[:4])
print("  hit_count =", len(hits1))

# ---------- 道 2：指纹 ----------
print()
print("== DAO2 FINGERPRINT ==")
db = fdb["components"]; dsig = fdb["sig_groups"]; dapi = fdb["api_groups"]
for r in recs:
    s1 = dsig.get(r["sig"])
    a1 = dapi.get(r["api"])
    s2 = [k for k, v in db.items() if v.get("sig") == r["sig"]]
    if s1 or a1 or s2:
        print("  ", r["name"], "| sig_hit", s1 if s1 else s2[:4], "| api_hit", a1)
comp = {}
for r in recs:
    key = (tuple(r["ins"]), r["in_n"], tuple(r["inames"][:3]))
    comp.setdefault(key, []).append(r["name"])
print("  -- composite key (ins-type-seq + in_n + first3 in names) groups with >1 --")
for k, v in comp.items():
    if len(v) > 1:
        print("   ", v, "|", k[1], k[2])
siggrp = {}
for r in recs:
    siggrp.setdefault(r["sig"], []).append(r["name"])
print("  -- intra-round identical sig (type-seq only, expected FP for REALxn) --")
for k, v in siggrp.items():
    if len(v) > 1:
        print("   ", v, "n=", len(v))

# ---------- 道 3：语义 ----------
print()
print("== DAO3 SEMANTIC (shared function_tags with registered items) ==")
tagidx = {}
for c in reg:
    for t in (c.get("function_tags") or []):
        tagidx.setdefault(t.lower(), []).append(c["name"])
for r in recs:
    hit = sorted({x for t in r["tokens"] for x in tagidx.get(t, [])})
    if hit:
        print("  ", r["name"], "| tokens", ",".join(r["tokens"]), "| shared", len(hit), hit[:5])
