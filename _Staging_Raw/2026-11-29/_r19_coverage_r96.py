# -*- coding: utf-8 -*-
"""R19 三集合覆盖率统计（入参 ∪ 中间量 ∪ 出口）

口径：
  - 三集合仅取 REAL/LREAL 量（R19 非有限闸的对象）。
  - 「闸覆盖」判据：该标识符在文件内出现 `<X> <> <X>` 形式（NaN 自反）。
    差值判据 `(<X> - <X>) <> 0.0` 单独统计，二者其一即视为被闸。
  - 出口集合 = VAR_OUTPUT 的 REAL/LREAL + 函数返回类型为 REAL/LREAL 时的「返回值」。
    返回值在 ST 中以函数名赋值，故用「出口分支是否写安全值 + 返回值是否被判」综合人工判定，
    本脚本给出机检底稿，最终归类由 S4 人工复核（脚本不代替裁决）。
"""
import json
import os
import re
import sys

LIB = r"C:\Library"
STG = os.path.join(LIB, "_Staging_Raw", "2026-11-29")


def strip_comments(src):
    src = re.sub(r"\(\*.*?\*\)", lambda m: "\n" * m.group(0).count("\n"), src, flags=re.S)
    return re.sub(r"//[^\n]*", "", src)


def parse(path):
    src = open(path, encoding="utf-8", errors="replace").read()
    code = strip_comments(src)
    sets = {"in": [], "mid": [], "out": [], "ret": None}
    sec = None
    for ln in code.split("\n"):
        s = ln.strip()
        m = re.match(r"^(VAR_INPUT|VAR_OUTPUT|VAR|VAR_TEMP|VAR_IN_OUT)\b", s, re.I)
        if m:
            sec = m.group(1).upper()
            continue
        if re.match(r"^END_VAR\b", s, re.I):
            sec = None
            continue
        if sec is None:
            continue
        dm = re.match(r"^([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*:\s*(.+?);", s)
        if not dm:
            continue
        typ = dm.group(2)
        base = typ.split(":=")[0].strip().upper()
        # 数组元素类型也算 REAL 量
        am = re.match(r"^ARRAY\s*\[[^\]]*\]\s*OF\s+(\w+)", base)
        if am:
            base = am.group(1)
        if base not in ("REAL", "LREAL"):
            continue
        for nm in [x.strip() for x in dm.group(1).split(",")]:
            key = "out" if sec == "VAR_OUTPUT" else ("in" if sec == "VAR_INPUT" else "mid")
            sets[key].append(nm)
    hm = re.search(r"^\s*(?:FUNCTION|FUNCTION_BLOCK)\s+\w+\s*:\s*(REAL|LREAL)", code, re.M)
    if hm:
        sets["ret"] = hm.group(1).upper()
    fn = re.search(r"^\s*FUNCTION\s+(\w+)", code, re.M)
    fname = fn.group(1) if fn else None
    return sets, code, fname, src


def gated(nm, code):
    """返回 (NaN自反, Inf差值) 两判据命中"""
    esc = re.escape(nm)
    nan = bool(re.search(r"\(\s*%s\s*<>\s*%s\s*\)" % (esc, esc), code))
    inf = bool(re.search(r"\(\s*%s\s*-\s*%s\s*\)\s*<>\s*0\.0" % (esc, esc), code))
    return nan, inf


def main():
    T = json.load(open(os.path.join(STG, "r96_targets.json"), encoding="utf-8"))
    rows, tot = [], dict(n=0, real=0, full=0, part=0, none=0)
    for x in T:
        p = os.path.join(LIB, x["category"], x["name"] + ".st")
        sets, code, fname, src = parse(p)
        nin = len(sets["in"])
        nmid = len(sets["mid"])
        nout = len(sets["out"]) + (1 if sets["ret"] else 0)
        tot["n"] += 1
        if nin + nmid + nout == 0:
            rows.append((x["no"], x["name"], "N/A", 0, 0, 0, "", "", ""))
            continue
        tot["real"] += 1
        def cov(names):
            un = [n for n in names if not any(gated(n, code))]
            return un
        un_in = cov(sets["in"])
        un_mid = cov(sets["mid"])
        un_out = cov(sets["out"])
        ret_gated = bool(fname) and any(re.search(r"\(\s*%s\s*<>\s*%s\s*\)" % (re.escape(fname), re.escape(fname)), code)
                                        for _ in [0])
        n_sets_done = sum(1 for u, s in ((un_in, sets["in"]), (un_mid, sets["mid"]), (un_out, sets["out"]))
                          if s and not u)
        n_sets = sum(1 for s in (sets["in"], sets["mid"], sets["out"]) if s)
        full = (not un_in and not un_mid and not un_out)
        if full:
            tot["full"] += 1
        elif not un_in and (un_mid or un_out):
            tot["part"] += 1
        else:
            tot["none"] += 1
        rows.append((x["no"], x["name"], "全" if full else "缺",
                     len(sets["in"]), len(sets["mid"]), nout,
                     ",".join(un_in[:4]), ",".join(un_mid[:4]), ",".join(un_out[:4])))
    print("%-3s %-36s %-4s %-4s %-4s %-4s %-26s %-26s %s"
          % ("#", "件", "覆盖", "入参", "中间", "出口", "入参未闸", "中间量未闸", "出口未闸"))
    for r in rows:
        print("%-3d %-36s %-4s %-4s %-4s %-4s %-26s %-26s %s" % r)
    print()
    print("统计：件 %d ｜ 含 REAL/LREAL %d ｜ 三集合全闸 %d ｜ 仅入参全闸(中间/出口有缺) %d ｜ 入参即缺 %d ｜ R19 N/A %d"
          % (tot["n"], tot["real"], tot["full"], tot["part"], tot["none"], tot["n"] - tot["real"]))


if __name__ == "__main__":
    main()
