# -*- coding: utf-8 -*-
"""NF_UNGUARDED 逐件核验：数组元素级双判是否存在、循环上界是否覆盖声明维度、标量是否已被判。"""
import json, os, re

STG = r"C:\Library\_Staging_Raw\2026-12-01"
LIB = r"C:\Library"
d = json.load(open(os.path.join(STG, "_gate_R103.json"), encoding="utf-8"))
items = [(r["path"], i) for r in d["results"] for i in r["issues"] if i["code"] == "R19_NF_UNGUARDED"]

print("共 %d 条" % len(items))
for path, i in items:
    L = open(os.path.join(LIB, path), encoding="utf-8", errors="replace").read().split("\n")
    code = [re.sub(r"//.*$", "", re.sub(r"\(\*.*?\*\)", "", x, flags=re.S)) for x in L]
    tgt = re.search(r"入参 (\w+)", i["detail"]).group(1)
    print("=" * 100)
    print("%s | L%d | 目标: %s" % (path, i["line"], tgt))

    # 声明（数组维度 / 标量类型）
    decl = None
    for k, ln in enumerate(L, 1):
        if re.match(r"^\s*%s\s*:" % re.escape(tgt), ln):
            decl = (k, ln.strip())
            break
    print("  声明: L%s %s" % (decl[0] if decl else "?", decl[1] if decl else "未找到"))
    m = re.search(r"ARRAY\s*\[\s*(\d+)\s*\.\.\s*(\d+)\s*\]", decl[1], re.I) if decl else None
    dim = (int(m.group(1)), int(m.group(2))) if m else None

    # 元素级双判
    hits = []
    for k, ln in enumerate(code, 1):
        if re.search(r"%s\s*\[[^\]]*\]\s*<>\s*%s\s*\[" % (re.escape(tgt), re.escape(tgt)), ln) or \
           (re.search(r"%s\s*\[" % re.escape(tgt), ln) and re.search(r"<>\s*0\.0", ln)):
            hits.append(k)
    print("  元素级 (x<>x)/((x-x)<>0.0) 命中行: %s" % (hits or "无"))

    # 若命中，检查其所在 FOR 循环上界常量与取值
    for h in hits:
        lo = max(1, h - 6)
        loop = None
        for k in range(h, lo - 1, -1):
            mm = re.search(r"FOR\s+\w+\s*:=\s*(\d+)\s+TO\s+([A-Z_0-9]+|\d+)", code[k - 1], re.I)
            if mm:
                loop = (k, mm.group(1), mm.group(2))
                break
        if loop:
            k, a, b = loop
            val = None
            if not b.isdigit():
                for kk, ln in enumerate(L, 1):
                    mv = re.match(r"^\s*%s\s*:\s*\w+\s*:=\s*(\d+)" % re.escape(b), ln)
                    if mv:
                        val = (kk, mv.group(1))
                        break
            ub = int(b) if b.isdigit() else (int(val[1]) if val else None)
            ok = dim and ub is not None and ub >= dim[1]
            print("     双判@L%d 位于 FOR L%d: %s..%s (上界=%s%s) → 覆盖声明[%s..%s]? %s"
                  % (h, k, a, b, ub, (" 常量@L%d" % val[0]) if val else "", dim[0] if dim else "?",
                     dim[1] if dim else "?", "是" if ok else "否/未知"))
    # 标量情形
    if not dim:
        found = [k for k, ln in enumerate(code, 1) if re.search(r"%s\s*<>\s*%s" % (re.escape(tgt), re.escape(tgt)), ln)
                 or (re.escape(tgt) in ln and "<>" in ln)]
        print("  标量非有限判命中行: %s" % (found or "无"))
