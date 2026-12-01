# -*- coding: utf-8 -*-
"""S5 R100 三道去重取证脚本（只读，不改任何件）
a) 名称：规范化后与 registry 2161 + 磁盘全部 .st 比对 + 批内互比
b) 签名指纹：入参名+类型+顺序 + 返回类型（sha1 16），与全库重算比对；另报 r82 类型序列指纹
   剔除全 REAL 桶（历史假阳性来源）
c) 语义：词根/function_tags/头注一句话 比对候选
"""
import os, re, json, hashlib, glob, io

LIB = r"C:\Library"
NEWLIST = os.path.join(LIB, "_Staging_Raw", "2026-12-01", "r100_recover44.txt")
OUT = os.path.join(LIB, "_Staging_Raw", "2026-12-01", "_s5_dedup_r100.json")

VAR_SEC = re.compile(r"^\s*VAR_(INPUT|OUTPUT|IN_OUT)\b", re.I)
DECL = re.compile(r"^\s*([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*:\s*([^;]+);", re.S)
PRE = re.compile(r"^(FB_|FC_|PRG_|I_|ST_|E_|F_)?(DL_)?", re.I)


def norm_type(t):
    t = re.sub(r":=.*$", "", t).strip()
    t = re.sub(r"\[[^\]]*\]", "[]", t)
    t = re.sub(r"\s+", "", t).upper()
    return t


def strip_comments(src):
    b = re.sub(r"\(\*.*?\*\)", lambda m: "\n" * m.group(0).count("\n"), src, flags=re.S)
    b = re.sub(r"//[^\n]*", "", b)
    return b


def parse(path):
    src = open(path, encoding="utf-8", errors="replace").read()
    body = strip_comments(src)
    name = os.path.splitext(os.path.basename(path))[0]
    kind = "FB" if re.search(r"\bFUNCTION_BLOCK\b", body, re.I) else \
           ("FC" if re.search(r"\bFUNCTION\b", body, re.I) else "OTHER")
    ret = None
    m = re.search(r"\bFUNCTION\s+[A-Za-z_]\w*\s*:\s*([A-Za-z_]\w*)", body, re.I)
    if m:
        ret = norm_type(m.group(1))
    else:
        m2 = re.search(r"\bFUNCTION\s+[A-Za-z_]\w*", body, re.I)
        if m2:
            ret = "BOOL"  # IEC 缺省
    ins, outs, inout = [], [], []
    cur = None
    for ln in body.split("\n"):
        u = ln.strip()
        if re.match(r"^VAR_INPUT\b", u, re.I):
            cur = ins; continue
        if re.match(r"^VAR_OUTPUT\b", u, re.I):
            cur = outs; continue
        if re.match(r"^VAR_IN_OUT\b", u, re.I):
            cur = inout; continue
        if re.match(r"^VAR\b", u, re.I):
            cur = None; continue
        if re.match(r"^END_VAR\b", u, re.I):
            cur = None; continue
        if cur is None:
            continue
        dm = DECL.match(u)
        if not dm:
            continue
        typ = norm_type(dm.group(2))
        for v in [x.strip() for x in dm.group(1).split(",") if x.strip()]:
            cur.append((v.lower(), typ))
    # 签名指纹 b：入参名+类型+顺序 + 返回类型
    sigfull_src = kind + "|" + ";".join("%s:%s" % (n, t) for n, t in ins) + "|R:" + str(ret or "")
    sigfull = hashlib.sha1(sigfull_src.encode()).hexdigest()[:16]
    # r82 类型序列指纹（对齐 _dedup_fingerprints.json）
    siglib_src = kind + "|I:" + ",".join(t for _, t in ins) + "|O:" + ",".join(t for _, t in outs) + \
                 "|IO:" + ",".join(t for _, t in inout)
    siglib = hashlib.sha1(siglib_src.encode()).hexdigest()[:16]
    in_types = [t for _, t in ins]
    all_real = bool(in_types) and all(t in ("REAL", "LREAL") for t in in_types)
    # 一句话功能：头注释首个非空功能行
    head = src.split("FUNCTION_BLOCK")[0] if kind == "FB" else src.split("FUNCTION ")[0]
    func = ""
    for ln in head.split("\n"):
        s = ln.strip(" */\t")
        if len(s) > 8 and not re.match(r"^[=\-#*]+$", s):
            func = s[:90]
            break
    norm = PRE.sub("", name).lower()
    toks = [t.lower() for t in re.findall(r"[A-Z]?[a-z]+|[A-Z]+(?![a-z])", name)]
    toks = [t for t in toks if t not in ("fb", "fc", "dl") and len(t) > 2]
    return dict(name=name, path=path.replace("\\", "/"), kind=kind, ret=ret,
                ins=[list(x) for x in ins], outs=[list(x) for x in outs],
                inout=[list(x) for x in inout],
                sigfull=sigfull, siglib=siglib, all_real=all_real,
                norm=norm, toks=sorted(set(toks)), func=func,
                sigfull_src=sigfull_src)


def main():
    new_paths = [l.strip() for l in io.open(NEWLIST, encoding="utf-8") if l.strip()]
    new = [parse(p.replace("/", os.sep)) for p in new_paths]
    new_names = {r["name"] for r in new}

    all_disk = sorted(glob.glob(os.path.join(LIB, "DL_*", "*.st")))
    old = []
    for p in all_disk:
        nm = os.path.splitext(os.path.basename(p))[0]
        if nm in new_names:
            continue
        try:
            old.append(parse(p))
        except Exception as e:
            print("SKIP", p, e)
    by_sigfull, by_siglib, by_name, by_norm = {}, {}, {}, {}
    for r in old:
        by_sigfull.setdefault(r["sigfull"], []).append(r)
        by_siglib.setdefault(r["siglib"], []).append(r)
        by_name.setdefault(r["name"].lower(), []).append(r)
        by_norm.setdefault(r["norm"], []).append(r)

    reg = json.load(io.open(os.path.join(LIB, "INDEX_REGISTRY.json"), encoding="utf-8"))
    reg_names = {c["name"] for c in reg["components"]}
    reg_tags = {c["name"]: c.get("function_tags", []) for c in reg["components"]}
    fpl = json.load(io.open(os.path.join(LIB, "_Staging_Raw", "_dedup_fingerprints.json"), encoding="utf-8"))
    fp_comp = fpl["components"]

    res = []
    for r in new:
        d = dict(name=r["name"], kind=r["kind"], ret=r["ret"],
                 n_in=len(r["ins"]), n_out=len(r["outs"]),
                 ins=[f"{n}:{t}" for n, t in r["ins"]],
                 outs=[f"{n}:{t}" for n, t in r["outs"]],
                 sigfull=r["sigfull"], siglib=r["siglib"], all_real=r["all_real"],
                 func=r["func"], toks=r["toks"])
        # a) 名称
        d["name_hit_registry"] = r["name"] in reg_names
        d["name_hit_disk"] = [x["name"] for x in by_name.get(r["name"].lower(), [])]
        d["name_hit_norm"] = sorted({x["name"] for x in by_norm.get(r["norm"], [])})
        # b) 签名
        d["sigfull_hit"] = sorted({(x["name"], x["path"]) for x in by_sigfull.get(r["sigfull"], [])})
        d["siglib_hit"] = sorted({x["name"] for x in by_siglib.get(r["siglib"], []) if not x["all_real"]})
        d["siglib_hit_allreal"] = sorted({x["name"] for x in by_siglib.get(r["siglib"], []) if x["all_real"]})
        # 语义候选：词根交集 ≥2 + 同目录/同族
        cand = []
        for o in old:
            inter = set(r["toks"]) & set(o["toks"])
            if len(inter) >= 2:
                cand.append((o["name"], sorted(inter), o["func"][:60]))
        cand.sort(key=lambda x: -len(x[1]))
        d["semantic_cands"] = cand[:8]
        d["fpl_sig_match"] = sorted([k for k, v in fp_comp.items() if v["sig"] == r["siglib"]])[:20]
        res.append(d)

    # 批内互比
    intra = []
    for i in range(len(new)):
        for j in range(i + 1, len(new)):
            a, b = new[i], new[j]
            row = None
            if a["sigfull"] == b["sigfull"]:
                row = ("SIGFULL", a["name"], b["name"], "入参名+类型+顺序+返回类型全同")
            elif a["siglib"] == b["siglib"] and not a["all_real"]:
                row = ("SIGLIB", a["name"], b["name"], "类型序列同（非全REAL桶）")
            elif a["norm"] == b["norm"]:
                row = ("NAME", a["name"], b["name"], "规范化名相同")
            if row:
                intra.append(row)

    payload = dict(n_new=len(new), n_old_disk=len(old),
                   n_registry=len(reg["components"]),
                   intra_hits=intra, items=res)
    json.dump(payload, io.open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("new", len(new), "old_disk", len(old), "registry", len(reg["components"]))
    print("INTRA HITS:")
    for x in intra:
        print("  ", x)
    print("=== per-file summary ===")
    for d in res:
        flags = []
        if d["name_hit_registry"]:
            flags.append("REG_NAME")
        if d["name_hit_disk"]:
            flags.append("DISK_NAME:" + ",".join(d["name_hit_disk"]))
        if d["name_hit_norm"]:
            flags.append("NORMDUP:" + ",".join(d["name_hit_norm"][:5]))
        if d["sigfull_hit"]:
            flags.append("SIGFULL:" + ",".join(x[0] for x in d["sigfull_hit"][:6]))
        if d["siglib_hit"]:
            flags.append("SIGLIB:" + ",".join(d["siglib_hit"][:6]))
        if d["all_real"]:
            flags.append("ALLREAL_BUCKET(剔除)")
        print("%-36s %s %-6s in=%d out=%d %s" % (d["name"], d["kind"], d["ret"], d["n_in"], d["n_out"],
                                                " | ".join(flags) or "-"))
        print("      sigfull=%s siglib=%s  fplmatch=%d  %s" %
              (d["sigfull"], d["siglib"], len(d["fpl_sig_match"]), d["func"][:70]))
        if d["semantic_cands"]:
            print("      sem:", "; ".join("%s(%s)" % (c[0], "/".join(c[1])) for c in d["semantic_cands"][:4]))
    print("OUT ->", OUT)


if __name__ == "__main__":
    main()
