# -*- coding: utf-8 -*-
"""R95 返修复裁专项扫查（只读）：Inf 双判覆盖率 + 出口赋值覆盖。
口径：REAL/LREAL 入参逐个列名，判据须同时含
  ① NaN 自反  (x <> x)
  ② Inf 差值自减 ((x - x) <> (x - x))
仅做 ① 的记为「只判 NaN = 未修」。
"""
import json, os, re, sys

LIB = r"C:\Library"
STG = os.path.join(LIB, "_Staging_Raw", "2026-11-25")


def strip_comments(s):
    s = re.sub(r"\(\*.*?\*\)", lambda m: "\n" * m.group(0).count("\n"), s, flags=re.S)
    s = re.sub(r"//[^\n]*", "", s)
    return s


def parse(path):
    raw = open(path, encoding="utf-8", errors="replace").read()
    code = strip_comments(raw)
    lines = code.split("\n")
    ins, outs, cur = [], [], None
    in_method = False
    for ln in lines:
        u = ln.strip().upper()
        if re.match(r"^METHOD\s+[A-Za-z_]", u, re.I):
            in_method = True
            cur = None
            continue
        if re.match(r"^END_METHOD\b", u):
            in_method = False
            cur = None
            continue
        if in_method:
            continue
        m = re.match(r"^(VAR_INPUT|VAR_OUTPUT|VAR_IN_OUT|VAR)\b", u)
        if m:
            cur = m.group(1)
            continue
        if u.startswith("END_VAR"):
            cur = None
            continue
        if cur in ("VAR_INPUT", "VAR_OUTPUT", "VAR_IN_OUT") and ":" in ln:
            d = re.match(r"^\s*([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*:\s*([A-Za-z_][\w\s\[\]\.]*?)\s*(?::=.*)?;", ln)
            if d:
                typ = d.group(2).strip().upper()
                for nm in [x.strip() for x in d.group(1).split(",")]:
                    if re.match(r"^(L?REAL)$", typ):
                        (ins if cur == "VAR_INPUT" else outs).append((nm, typ))
    body = code
    rows = []
    for nm, typ in ins:
        nan = re.search(r"\(\s*%s\s*<>\s*%s\s*\)" % (nm, nm), body) is not None
        inf = re.search(r"\(\s*%s\s*-\s*%s\s*\)\s*<>\s*\(\s*%s\s*-\s*%s\s*\)" % (nm, nm, nm, nm),
                        body) is not None
        rows.append({"name": nm, "type": typ, "nan": nan, "inf": inf})
    outrows = []
    for nm, typ in outs:
        assigned = re.search(r"\b%s\s*(?:\[[^\]]*\])?\s*(?:\.[A-Za-z_]\w*)?\s*:=" % re.escape(nm), body) is not None
        outrows.append({"name": nm, "type": typ, "assigned": assigned})
    return rows, outrows, raw


def main():
    files = [l.strip() for l in open(os.path.join(STG, "_r95rc_files.txt"), encoding="utf-8") if l.strip()]
    detail, nofloat = [], []
    full = part = zero = 0
    for f in files:
        ins, outs, raw = parse(f)
        if not ins:
            nofloat.append(os.path.basename(f))
            continue
        miss_inf = [r["name"] for r in ins if not r["inf"]]
        miss_nan = [r["name"] for r in ins if not r["nan"]]
        if not miss_inf:
            full += 1
        elif len(miss_inf) == len(ins):
            zero += 1
        else:
            part += 1
        detail.append({"file": os.path.relpath(f, LIB), "name": os.path.basename(f)[:-3],
                       "params": ins, "n_params": len(ins),
                       "inf_covered": len(ins) - len(miss_inf), "missing_inf": miss_inf,
                       "missing_nan": miss_nan,
                       "outputs": outs,
                       "out_unassigned": [o["name"] for o in outs if not o["assigned"]],
                       "level": "full" if not miss_inf else ("none" if len(miss_inf) == len(ins) else "partial")})
    print("浮点件 %d ｜ Inf 双判全量 %d ｜ 部分 %d ｜ 全缺 %d ｜ 无浮点入参 %d"
          % (len(detail), full, part, zero, len(nofloat)))
    for d in detail:
        flag = {"full": "OK ", "partial": "PART", "none": "NONE"}[d["level"]]
        print("%s %-38s %d/%d %s" % (flag, d["name"], d["inf_covered"], d["n_params"],
                                     ("缺:" + ",".join(d["missing_inf"])) if d["missing_inf"] else ""))
        if d["out_unassigned"]:
            print("      !! VAR_OUTPUT 未赋值:", ",".join(d["out_unassigned"]))
    json.dump({"files": detail, "no_float": nofloat,
               "full": full, "partial": part, "none": zero},
              open(os.path.join(STG, "_r95rc_inf.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)


main()
