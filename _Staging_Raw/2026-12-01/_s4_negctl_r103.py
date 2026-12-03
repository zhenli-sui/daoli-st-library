# -*- coding: utf-8 -*-
"""S4 负向对照：对 5 件正样本投毒，验证 L2 闸非空转。不改任何业务源文件（只写副本到 _neg_s4/）。"""
import json, os, re, subprocess, time

STG = r"C:\Library\_Staging_Raw\2026-12-01"
tg = json.load(open(os.path.join(STG, "r103_targets.json"), encoding="utf-8"))
base = {t["name"] + ".st": os.path.join(r"C:\Library", t["category"], t["name"] + ".st")
        for t in tg}

PICKS = [
    ("FB_DL_AsphaltDrumTempCtrl.st", "no_end_if"),
    ("FB_DL_SmtPickBlowSeq.st", "undeclared_symbol"),
    ("FC_DL_AsphaltBinderFilmCalc.st", "no_end_var"),
    ("FB_DL_AsuExpanderSpeedGuard.st", "assign_token_poison"),
    ("FC_DL_SaltCrystMetastableWidthCalc.st", "no_end_method"),
]

D = os.path.join(STG, "_neg_s4")
os.makedirs(D, exist_ok=True)


def poison(src, kind):
    if kind == "no_end_if":
        return src.replace("END_IF", "", 1)
    if kind == "undeclared_symbol":
        return re.sub(r"(END_VAR)", r"\1\n_s4Undeclared := 1.0;", src, count=1)
    if kind == "no_end_var":
        return src.replace("END_VAR", "", 1)
    if kind == "assign_token_poison":
        return src.replace(":=", "=>", 1)
    if kind == "no_end_method":
        # 插一个永不闭合的 METHOD 块
        return re.sub(r"(VAR_INPUT)", "METHOD mS4Probe : BOOL\n\\1", src, count=1)
    return src


po = []
for name, kind in PICKS:
    p = base[name]
    src = open(p, encoding="utf-8", errors="replace").read()
    q = poison(src, kind)
    pp = os.path.join(D, name.replace(".st", "__" + kind + ".st"))
    open(pp, "w", encoding="utf-8").write(q)
    po.append((pp, kind, q != src))

out = os.path.join(STG, "_l2_negctl_R103_S4.json")
cmd = ["python", r"C:\Library\_tools\l2_check.py"] + [x[0] for x in po] + \
      ["--no-cache", "--jobs", "1", "--out", out]
t0 = time.perf_counter()
r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
el = time.perf_counter() - t0
print(r.stdout)
print("rc =", r.returncode, "| 耗时 %.2fs" % el)

res = json.load(open(out, encoding="utf-8"))
hit = 0
for (pp, kind, changed), rr in zip(po, res["results"]):
    caught = not rr["pass"]
    hit += caught
    print("  %-6s %-22s 变异生效=%-5s L2捕获=%-5s %s"
          % ("OK" if caught else "MISS", kind, changed, caught, rr["first_error"][:80]))
print("负向对照命中率: %d/5" % hit)
