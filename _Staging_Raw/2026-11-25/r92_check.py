# -*- coding: utf-8 -*-
import os, re

BASE = r"C:\Library"
ITEMS = [
 ("DL_Motion","FC_DL_MecanumWheelInverseCalc"),("DL_Motion","FC_DL_MecanumWheelForwardCalc"),
 ("DL_Motion","FC_DL_DiffDriveOdometryCalc"),("DL_Motion","FC_DL_PurePursuitCurvatureCalc"),
 ("DL_Motion","FC_DL_StanleySteerAngleCalc"),("DL_Motion","FC_DL_AckermannSteerPairCalc"),
 ("DL_Motion","FC_DL_WheelSlipRatioCalc"),("DL_Motion","FC_DL_AgvSpeedLimitProfileCalc"),
 ("DL_Motion","FC_DL_AgvChargeDockAlignCalc"),("DL_Motion","FB_DL_AgvPathTrackSeq"),
 ("DL_Process","FC_DL_PotlineBathRatioCalc"),("DL_Process","FC_DL_PotlineAluminaFeedRateCalc"),
 ("DL_Process","FC_DL_PotlineAnodeEffectEnergyCalc"),("DL_Process","FC_DL_PotlineCellVoltageBudgetCalc"),
 ("DL_Process","FC_DL_PotlineCurrentEfficiencyCalc"),("DL_Process","FC_DL_PotlineBathTempDeviationCalc"),
 ("DL_Process","FC_DL_PotlineMetalLevelCalc"),("DL_Process","FC_DL_PotlineBusbarShuntCalc"),
 ("DL_Process","FC_DL_PotlineCrustBreakerEnergyCalc"),("DL_Process","FB_DL_PotlineAnodeChangeSeq"),
 ("DL_Device","FC_DL_BushingTempZoneCalc"),("DL_Device","FC_DL_BushingDwellFlowCalc"),
 ("DL_Device","FC_DL_FiberDiameterFromDrawRateCalc"),("DL_Device","FC_DL_WinderTraversePitchCalc"),
 ("DL_Device","FC_DL_SizeApplicatorPickupCalc"),("DL_Device","FC_DL_StrandTensionAtWinderCalc"),
 ("DL_Device","FC_DL_BushingPowerBalanceCalc"),("DL_Device","FC_DL_FiberCoolingAirflowCalc"),
 ("DL_Device","FC_DL_CakeMoistureDryCalc"),("DL_Device","FB_DL_BushingDrawStartSeq"),
 ("DL_Process","FC_DL_MashStepInfusionCalc"),("DL_Process","FC_DL_WortAerationRateCalc"),
 ("DL_Process","FC_DL_WortBoilEvaporationCalc"),("DL_Process","FC_DL_FermentAttenuationCalc"),
 ("DL_Process","FC_DL_YeastPitchRateCalc"),("DL_Process","FC_DL_DiacetylRestWindowCalc"),
 ("DL_Process","FC_DL_KegFillingCounterPressureCalc"),("DL_Process","FC_DL_CipCausticStrengthCalc"),
 ("DL_Process","FC_DL_BeerCoolingLoadCalc"),("DL_Process","FB_DL_BrewFermentTempRampSeq"),
]

def strip_comments(src):
    s = re.sub(r"\(\*.*?\*\)", "", src, flags=re.S)      # 块注释
    out = []
    for L in s.splitlines():
        i = L.find("//")
        out.append(L[:i] if i >= 0 else L)               # 行注释
    return "\n".join(out)

def cnt(pat, txt):
    return len(re.findall(pat, txt))

CAST = re.compile(r"(?<!TO_)\b(?:LREAL|DWORD|UINT|INT|REAL|BOOL|WORD|DINT|SINT|TIME)\s*\(")
rows, fails = [], []

for idx, (d, name) in enumerate(ITEMS, 1):
    p = os.path.join(BASE, d, name + ".st")
    if not os.path.isfile(p):
        rows.append((idx, name, 0, 0, "缺失")); fails.append((idx, name, ["missing"])); continue
    src = open(p, encoding="utf-8").read()
    code = strip_comments(src)
    total = len(src.splitlines())
    nonblank = sum(1 for L in src.splitlines() if L.strip())
    isfb = name.startswith("FB_")
    probs = []

    if isfb:
        if not re.search(r"^\s*END_FUNCTION_BLOCK\s*$", code, re.M): probs.append("no END_FUNCTION_BLOCK")
    else:
        if not re.search(r"^\s*END_FUNCTION\s*$", code, re.M): probs.append("no END_FUNCTION")
    if not re.search(r"^(FUNCTION|FUNCTION_BLOCK)\s+" + name, code, re.M): probs.append("no POU header")
    for bad in ["// 略", "//同上", "// 同上", "TODO", "FIXME", "待补"]:
        if bad in src: probs.append("placeholder:" + bad)
    if "..." in src: probs.append("ellipsis")
    for bad in ["%I", "%Q", "VAR_GLOBAL", "VAR_EXTERNAL", "PROPERTY", "METHOD", "DOWNTO"]:
        if bad in code: probs.append("forbidden:" + bad)
    m = CAST.search(code)
    if m: probs.append("cast:" + m.group(0))
    for t in ["IF", "CASE", "TYPE"]:
        if cnt(r"\b%s\b" % t, code) != cnt(r"\bEND_%s\b" % t, code):
            probs.append("%s/END_%s=%d/%d" % (t, t, cnt(r"\b%s\b" % t, code), cnt(r"\bEND_%s\b" % t, code)))
    if cnt(r"\bFOR\b", code) + cnt(r"\bWHILE\b", code) != cnt(r"\bDO\b", code):
        probs.append("FOR/WHILE/DO")
    if cnt(r"\bREPEAT\b", code) != cnt(r"\bEND_REPEAT\b", code): probs.append("REPEAT")
    if code.count("(") - code.count(")"): probs.append("paren %d/%d" % (code.count("("), code.count(")")))
    for L in code.splitlines():                              # VAR 行分号必须在注释前
        if re.match(r"^\s*[A-Za-z_]\w*\s*:\s*[A-Za-z_]", L) and not L.strip().endswith(";") \
           and not L.strip().endswith(","):
            probs.append("no-semicolon:" + L.strip()[:34])
    for L in src.splitlines():                               # 声明行分号须在 // 之前
        if "//" in L and re.match(r"^\s*[A-Za-z_]\w*\s*:\s*[A-Za-z_]", L):
            head = L.split("//")[0].rstrip()
            if not (head.endswith(";") or head.endswith(",")):
                probs.append("semi-after-comment:" + L.strip()[:34])
    if isfb:
        if "xFault" not in src or "uErrorId" not in src: probs.append("missing xFault/uErrorId")
        if "CASE" not in code or not re.search(r"\bELSE\b", code): probs.append("no CASE/ELSE")
        if cnt(r"t[oO]n\w*\(IN\s*:=", code) < 3: probs.append("TON<3")
        if not re.search(r"16#0002_93\d\d", code): probs.append("no 93xx")
    else:
        if "bValid" not in src or "uErrorId" not in src: probs.append("missing bValid/uErrorId")
        for seg in ["段 0", "段 1", "段 2", "段 3", "段 4"]:
            if seg not in src: probs.append("no " + seg)
        if not re.search(r"16#0002_92\d\d", code): probs.append("no 92xx")
    weird = [c for c in set(code) if 0x370 <= ord(c) <= 0x3FF or 0x400 <= ord(c) <= 0x4FF]
    if weird: probs.append("greek/cyrillic-in-code")
    lo, hi = (110, 300) if isfb else (20, 90)
    if not (lo <= total <= hi): probs.append("lines %d out of %d~%d" % (total, lo, hi))

    rows.append((idx, name, total, nonblank, "OK" if not probs else "; ".join(probs)))
    if probs: fails.append((idx, name, probs))

print("%-4s %-38s %6s %6s  %s" % ("No", "Name", "Lines", "NB", "State"))
print("-" * 104)
for r in rows:
    print("%-4d %-38s %6d %6d  %s" % r)
print("-" * 104)
print("PASS %d / %d" % (sum(1 for r in rows if r[4].startswith("OK")), len(ITEMS)))
if fails:
    print("\n=== 待修 ===")
    for f in fails: print(f)
