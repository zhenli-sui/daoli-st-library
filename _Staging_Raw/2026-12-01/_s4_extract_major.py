# -*- coding: utf-8 -*-
"""提取 _gate_R103.json 的全部 MAJOR，按件汇总，供 S4 逐条人工比对。"""
import json, os, collections

STG = r"C:\Library\_Staging_Raw\2026-12-01"
d = json.load(open(os.path.join(STG, "_gate_R103.json"), encoding="utf-8"))

MAJ = collections.defaultdict(list)
for r in d["results"]:
    for i in r["issues"]:
        if i["level"] in ("BLOCK", "MAJOR"):
            MAJ[r["path"]].append(i)

tot = sum(len(v) for v in MAJ.values())
print("MAJOR+BLOCK 总条数 =", tot, "| 涉及件数 =", len(MAJ))
codes = collections.Counter(i["code"] for v in MAJ.values() for i in v)
print("按码统计:", dict(codes))
print()
for path in sorted(MAJ, key=lambda p: (-len(MAJ[p]), p)):
    print("### %s  (%d 条)" % (path, len(MAJ[path])))
    for i in MAJ[path]:
        print("   L%-4d %-18s %s" % (i["line"], i["code"], i["detail"]))
print()
print("PASS 件（无 MAJOR/BLOCK）:")
for r in d["results"]:
    if not MAJ.get(r["path"]):
        print("   ", r["path"])
