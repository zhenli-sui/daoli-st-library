# -*- coding: utf-8 -*-
"""抽取每件 EXIT_FROZEN 的「最终裁决块」全文（决定故障侧是否改写出口）+ 出口预置块。"""
import json, os, re

STG = r"C:\Library\_Staging_Raw\2026-12-01"
LIB = r"C:\Library"
d = json.load(open(os.path.join(STG, "_gate_R103.json"), encoding="utf-8"))
items = [(r["path"], i) for r in d["results"] for i in r["issues"] if i["code"] in ("R19_EXIT_FROZEN", "R19_EXIT_MISS")]


def strip_c(s):
    s = re.sub(r"\(\*.*?\*\)", "", s, flags=re.S)
    return re.sub(r"//.*$", "", s)


seen = set()
for path, i in items:
    if path in seen:
        continue
    seen.add(path)
    L = open(os.path.join(LIB, path), encoding="utf-8", errors="replace").read().split("\n")
    code = [strip_c(x) for x in L]
    m = re.search(r"：(.+)$", i["detail"])
    outs = [x.strip() for x in m.group(1).split(",")] if m else []
    if not outs:
        print("=" * 104)
        print("%s | 机检 L%d | %s | 出口解析为空，跳过自动定位" % (path, i["line"], i["detail"][:60]))
        continue
    print("=" * 104)
    print("%s | 机检 L%d | 出口: %s" % (path, i["line"], ", ".join(outs)))

    # 找最终裁决块：包含对 outs 首个元素写入的行（唯一写点），回溯其所属最外层 IF
    target = None
    for k, ln in enumerate(code, 1):
        if re.match(r"^\s*%s\s*(\[[^\]]*\])?\s*:=" % re.escape(outs[0]), ln) and "__" not in ln:
            target = k
    # 找 target 之前最近的「顶层」IF（缩进 0）
    start = None
    for k in range(target or 1, 0, -1):
        if re.match(r"^IF\b", code[k - 1].strip().upper()) and not L[k - 1].startswith((" ", "\t")):
            start = k
            break
    if not start:
        for k, ln in enumerate(code, 1):
            if re.match(r"^IF\b", ln.strip().upper()) and re.search(r"_bFin", ln) and not L[k - 1].startswith((" ", "\t")):
                start = k
    if start:
        depth = 0
        for k in range(start, len(code) + 1):
            ln = code[k - 1]
            print("  L%-4d %s" % (k, L[k - 1].rstrip()[:120]))
            depth += len(re.findall(r"\bIF\b", ln)) - len(re.findall(r"\bEND_IF\b", ln))
            if depth <= 0:
                break
    else:
        print("  !! 未定位到最终裁决块（需人工）")

    # 段1 预置块：首个可执行语句到第一个 _bFin := 之间
    st = None
    for k, ln in enumerate(code, 1):
        if re.match(r"^\s*_bFin\s*:=", ln):
            st = k
            break
    if st:
        print("  --- 段1 预置区（首语句 ~ 入参闸前，仅打印对出口/保持量的赋值）---")
        for k in range(1, st):
            if re.match(r"^\s*([A-Za-z_]\w*)(\[[^\]]*\])?\s*:=", code[k - 1]):
                print("  L%-4d %s" % (k, L[k - 1].strip()[:110]))
