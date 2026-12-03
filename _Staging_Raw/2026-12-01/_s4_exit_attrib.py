# -*- coding: utf-8 -*-
"""S4 出口归因器：把每条对出口的赋值归类为
   顶层无条件预置 / 故障侧（NOT _bFin|NOT _bOutFin|NOT _bDom|_bTripLatch|bFault） / 正常侧。
不做判定，只出证据；判定由 S4 落笔。
"""
import json, os, re

STG = r"C:\Library\_Staging_Raw\2026-12-01"
LIB = r"C:\Library"

d = json.load(open(os.path.join(STG, "_gate_R103.json"), encoding="utf-8"))
items = []
for r in d["results"]:
    for i in r["issues"]:
        if i["code"] in ("R19_EXIT_FROZEN", "R19_EXIT_MISS"):
            items.append((r["path"], i))

FAULT = re.compile(r"NOT\s+_bFin|NOT\s+_bOutFin|NOT\s+_bDom|_bTripLatch|NOT\s+bEnable|_bTrip\b", re.I)


def strip_c(s):
    s = re.sub(r"\(\*.*?\*\)", "", s, flags=re.S)
    return re.sub(r"//.*$", "", s)


print("%-46s %-16s %-7s %-7s %s" % ("文件", "出口", "闸前预置", "故障改写", "故障侧证据行"))
print("-" * 118)
summary = {}
for path, i in items:
    L = open(os.path.join(LIB, path), encoding="utf-8", errors="replace").read().split("\n")
    code = [strip_c(x) for x in L]
    m = re.search(r"：(.+)$", i["detail"])
    outs = [x.strip() for x in m.group(1).split(",")] if m else []

    # 控制流栈：记录每行所处的 IF 条件链
    stack = []          # [(cond, branch_kind)]
    ctx = [None] * (len(code) + 1)
    for k, ln in enumerate(code, 1):
        s = ln.strip()
        up = s.upper()
        # 记录本行所处上下文（在开块之前）
        ctx[k] = list(stack)
        if re.match(r"^IF\b", up):
            stack.append([s, "IF"])
        elif re.match(r"^ELSIF\b", up) and stack:
            stack[-1] = [s, "ELSIF"]
        elif re.match(r"^ELSE\b", up) and stack:
            stack[-1][1] = "ELSE"
        elif re.match(r"^END_IF\b", up) and stack:
            stack.pop()

    for o in outs:
        apat = re.compile(r"^\s*%s\s*(\[[^\]]*\])?\s*:=" % re.escape(o))
        presets, faults = [], []
        for k, ln in enumerate(code, 1):
            if not apat.match(ln):
                continue
            ins = [c[0] for c in ctx[k]]
            inloop = any(re.match(r"^\s*FOR\b", c, re.I) for c in ins)
            guarded = [c for c in ins if FAULT.search(c)]
            if guarded:
                faults.append((k, L[k - 1].strip()[:78]))
            elif not ins or (inloop and not any(re.match(r"^\s*IF\b", c, re.I) for c in ins)):
                presets.append((k, L[k - 1].strip()[:70]))
        ok_p = bool(presets)
        ok_f = bool(faults)
        print("%-46s %-16s %-7s %-7s %s" % (os.path.basename(path)[:45], o,
                                            "有" if ok_p else "无", "有" if ok_f else "无",
                                            (faults[0][1] if faults else (presets[0][1] if presets else ""))[:70]))
        summary.setdefault(path, []).append({"out": o, "preset": ok_p, "fault_write": ok_f,
                                             "preset_lines": [x[0] for x in presets],
                                             "fault_lines": [x[0] for x in faults]})
    print("-" * 118)

json.dump({"total_items": len(items), "by_file": summary},
          open(os.path.join(STG, "_s4_exit_attrib.json"), "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
print("已写 _s4_exit_attrib.json")
