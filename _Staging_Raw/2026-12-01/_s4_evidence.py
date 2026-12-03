# -*- coding: utf-8 -*-
"""S4 逐条裁决辅助：为每条 MAJOR 抽取源码证据，不做判定（判定由 S4 人工做）。"""
import json, os, re, sys

STG = r"C:\Library\_Staging_Raw\2026-12-01"
LIB = r"C:\Library"

d = json.load(open(os.path.join(STG, "_gate_R103.json"), encoding="utf-8"))
items = []
for r in d["results"]:
    for i in r["issues"]:
        if i["level"] in ("BLOCK", "MAJOR"):
            items.append((r["path"], i))

want = sys.argv[1] if len(sys.argv) > 1 else "ALL"


def load(path):
    return open(os.path.join(LIB, path), encoding="utf-8", errors="replace").read().split("\n")


def strip_c(s):
    s = re.sub(r"\(\*.*?\*\)", "", s, flags=re.S)
    return re.sub(r"//.*$", "", s)


for path, i in items:
    if want != "ALL" and i["code"] != want:
        continue
    L = load(path)
    code = [strip_c(x) for x in L]
    names = re.findall(r"：([A-Za-z_0-9, ]+)$", i["detail"])
    outs = [x.strip() for x in names[0].split(",")] if names else []
    print("=" * 100)
    print("%s | L%d %s | 涉及量: %s" % (path, i["line"], i["code"], outs or i["detail"][:60]))

    if i["code"] in ("R19_EXIT_FROZEN", "R19_EXIT_MISS"):
        # 1) 段1 出口预置：顶层（无缩进）赋值
        pres = [k for k, ln in enumerate(code, 1)
                if re.match(r"^[A-Za-z_]\w*\s*:=", ln.strip()) and ln.startswith(re.sub(r"\s+$", "", ln)) is not None]
        print("-- A. 出口预置（顶层赋值，行号） --")
        for k, ln in enumerate(code, 1):
            m = re.match(r"^\s*([A-Za-z_]\w*)\s*:=\s*([^;]+);", ln)
            if m and m.group(1) in outs and not ln.startswith(("    ", "\t", "  ")):
                print("   L%-4d %s := %s" % (k, m.group(1), m.group(2).strip()))
        # 2) 最终裁决段：定位所有 IF (NOT _bFin)/IF NOT _bFin 分支及其 body
        print("-- B. 裁决段（含 _bFin / _bOutFin / bFault 的结构） --")
        idxs = [k for k, ln in enumerate(code, 1)
                if re.search(r"\b(NOT\s+_bFin|NOT\s+_bDom|_bOutFin|bFault\s*:=|RETURN)", ln)]
        for k in idxs:
            print("   L%-4d %s" % (k, L[k - 1].strip()[:110]))
        # 3) 故障分支内是否改写各出口
        print("-- C. 故障裁决块正文 --")
        start = None
        for k, ln in enumerate(code, 1):
            if re.search(r"IF\s+\(?\s*NOT\s+_bFin", ln):
                start = k
                break
        if start:
            depth = 0
            for k in range(start, min(start + 90, len(code) + 1)):
                ln = code[k - 1]
                print("   L%-4d %s" % (k, L[k - 1].rstrip()[:118]))
                depth += len(re.findall(r"\bIF\b", ln)) - len(re.findall(r"\bEND_IF\b", ln))
                if depth <= 0 and k > start:
                    break
        print("-- D. 出口是否在文件内任一故障路径被写安全值（粗查） --")
        for o in outs:
            hits = [(k, L[k - 1].strip()[:70]) for k, ln in enumerate(code, 1)
                    if re.match(r"^\s*%s\s*:=" % re.escape(o), ln)]
            print("   %-18s 赋值点 %s" % (o, hits if hits else "无"))

    elif i["code"] == "R19_NF_UNGUARDED":
        arr = i["detail"].split("入参 ")[1].split(" ")[0]
        print("-- A. 数组 %s 声明 --" % arr)
        for k, ln in enumerate(L, 1):
            if re.search(r"\b%s\b" % re.escape(arr), ln) and re.search(r"ARRAY", ln, re.I):
                print("   L%-4d %s" % (k, ln.strip()[:110]))
        print("-- B. 数组元素被使用的位置 + 上下文窗口 --")
        shown = set()
        for k, ln in enumerate(code, 1):
            if re.search(r"\b%s\s*\[" % re.escape(arr), ln):
                lo, hi = max(1, k - 12), min(len(code), k + 8)
                for j in range(lo, hi + 1):
                    if j in shown:
                        continue
                    shown.add(j)
                    print("   L%-4d %s" % (j, L[j - 1].rstrip()[:118]))
                print("   ----")
        print("-- C. 元素级双判出现处（(x<>x) 或 ((x-x)<>0.0)） --")
        for k, ln in enumerate(code, 1):
            if re.search(r"\(\s*\w+\s*<>\s*\w+", ln) or re.search(r"<>\s*0\.0", ln):
                print("   L%-4d %s" % (k, L[k - 1].strip()[:118]))

    elif i["code"] == "R21_NO_SAFE_INIT":
        var = i["detail"].split("保持量 ")[1].split(" ")[0]
        print("-- A. 声明（类型 / 是否带初值） --")
        for k, ln in enumerate(L, 1):
            if re.match(r"^\s*%s\s*:" % re.escape(var), ln):
                print("   L%-4d %s" % (k, ln.strip()[:118]))
        print("-- B. 全部写入点 --")
        for k, ln in enumerate(code, 1):
            if re.search(r"\b%s\b" % re.escape(var), ln):
                print("   L%-4d %s" % (k, L[k - 1].strip()[:112]))
print("=" * 100)
print("共 %d 条（筛选=%s）" % (len([1 for p, i in items if want in ('ALL', i['code'])]), want))
