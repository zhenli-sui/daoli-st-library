# -*- coding: utf-8 -*-
"""R178 核验：换序复测 8 件 + 负向对照 3 件 + 撞名终检。"""
import io, os, re, subprocess

LIB = r"C:\Library"
PLC = os.path.join(LIB, "_tools", "rusty", "plc.exe")
STUB = os.path.join(LIB, "_tools", "rusty", "iec_std_stub.st")
ANSI = re.compile(r"\x1b\[[0-9;]*m")
TODAY = os.path.join(LIB, "_Staging_Raw", "2026-12-12")

SAMPLE = [
    r"DL_Process\FC_DL_SodaAshCausticizingEffCalc.st",
    r"DL_Process\FC_DL_StyreneDehydroSteamRatioCalc.st",
    r"DL_Process\FC_DL_CementAlkaliBypassRatioCalc.st",
    r"DL_Process\FC_DL_HemoDialysisFlowBalanceChk.st",
    r"DL_Process\FC_DL_LaserWeldHeatInputCalc.st",
    r"DL_Comm\FC_DL_IEC61850GooseHeaderChk.st",
    r"DL_Diag\FC_DL_DiagHampelFilterChk.st",
    r"DL_Diag\FC_DL_DiagCusumDriftChk.st",
]

def run(a, b):
    r = subprocess.run([PLC, "--check", a, b], capture_output=True, text=True,
                       encoding="utf-8", errors="ignore")
    o = ANSI.sub("", (r.stdout or "") + (r.stderr or ""))
    return r.returncode, ("error[" in o)

print("=== 换序复测（stub 与源对调）===")
okc = 0
for rel in SAMPLE:
    p = os.path.join(LIB, rel)
    rc1, e1 = run(STUB, p)   # 正常顺序
    rc2, e2 = run(p, STUB)   # 换序
    good = (rc1 == 0 and not e1 and rc2 == 0 and not e2)
    okc += 1 if good else 0
    print("  %-46s 正序 rc=%d err=%s ｜ 换序 rc=%d err=%s  %s"
          % (os.path.basename(rel), rc1, e1, rc2, e2, "一致" if good else ">>> 不一致"))
print("换序一致 %d/%d" % (okc, len(SAMPLE)))

print("\n=== 负向对照（必须真实出码）===")
NEG = ["E048_undef_call.st", "E006_missing_semicolon.st", "E037_string_to_int.st"]
codes = []
for f in NEG:
    p = os.path.join(TODAY, f)
    if not os.path.exists(p):
        print("  缺文件", f)
        continue
    rc, has = run(STUB, p)
    o = ANSI.sub("", subprocess.run([PLC, "--check", STUB, p], capture_output=True,
                                    text=True, encoding="utf-8", errors="ignore").stdout or "")
    m = re.findall(r"error\[(E\d+)\]", o)
    codes.append(m[0] if m else "NONE")
    print("  %-28s rc=%d 出码=%s  %s" % (f, rc, m[:2], "OK" if m else ">>> 未出码"))
print("负向真实出码 %d/%d  实际码=%s" % (sum(1 for c in codes if c != "NONE"), len(NEG), codes))
