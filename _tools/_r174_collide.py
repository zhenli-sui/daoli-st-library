# -*- coding: utf-8 -*-
"""R174 撞名爆搜：候选名 vs 全库既有名（子串双向 + 核心词），并预演归桶。"""
import json, io, os, sys, re
sys.path.insert(0, r"C:\Library\_tools")
from unit_audit import bucket_of

REG = r"C:\Library\INDEX_REGISTRY.json"
d = json.load(io.open(REG, encoding="utf-8"))
comps = d["components"]
exist = [c["name"].lower() for c in comps]

NAMES = """
FC_DL_LimeKilnCalcinationZoneCalc
FC_DL_LimeKilnFreeLimeResidualChk
FC_DL_CementRawMillDiffPressChk
FC_DL_CementKilnBaghousePulseChk
FC_DL_CementGrateCoolerAirSplitCalc
FC_DL_FloatGlassTinBathGasRatioCalc
FC_DL_GlassTemperQuenchPressChk
FC_DL_InsulatingGlassDewPointChk
FC_DL_CeramicRollerKilnZoneRampCalc
FC_DL_CeramicGlazeDensityAdjust
FC_DL_TextileRovingEndBreakCalc
FC_DL_TextileWarpingBeamTensionCalc
FC_DL_TextileSizingPickupCalc
FC_DL_TextileStenterOverfeedCalc
FC_DL_BrewMashTunStepTempCalc
FC_DL_WineryMalolacticChk
FC_DL_MeatDeboningYieldCalc
FC_DL_ColdStoreDefrostCycleSched
FC_DL_PharmaTabletPressForceChk
FC_DL_PharmaLyophilStopperingChk
FC_DL_BaggageReclaimBeltLoadCalc
FB_DL_VanadiumFlowBatterySocEst
FC_DL_CablePartialDischargeSevCalc
FC_DL_RecloserSequenceCoordChk
FC_DL_BackupAutoTransferLogicChk
FC_DL_QuayCraneSpreaderSwayChk
FC_DL_ARINC1553CommandFrameChk
FC_DL_FlexRayCycleFrameSlotChk
FC_DL_NMEA2000PgnFrameAssemble
FC_DL_ISOBUS11783FrameAckChk
FC_DL_C37118PhasorFrameScaleCalc
FC_DL_IEC608705101FrameAddrChk
FC_DL_LonWorksFrameChecksumCalc
FC_DL_WMBusFrameModeChk
FC_DL_ASiSlaveFrameTimeoutChk
FC_DL_ControlNetFrameNUTChk
FC_DL_DiagWienerProcessRulCalc
FC_DL_DiagGammaProcessDegradeCalc
FC_DL_DiagPropCoxHazardChk
FC_DL_DiagResidualGenChk
FC_DL_DiagPcaContributionCalc
FC_DL_DiagCepstrumIndexCalc
FC_DL_DiagOrderTrackingAmpCalc
FC_DL_DiagTorsionalVibChk
FC_DL_DiagMisfireCrankSpeedChk
FC_DL_DiagOilFerrographyIndexCalc
FC_DL_DiagTanDeltaTrendChk
FC_DL_DiagBatteryResistanceChk
FC_DL_MaintSafetyStockReorderCalc
""".split()

CAT = {}
for n in NAMES:
    if n in ("FB_DL_VanadiumFlowBatterySocEst",):
        CAT[n] = ("DL_Process", "FB")
    elif "Diag" in n or "Maint" in n:
        CAT[n] = ("DL_Diag", "FC")
    elif "Frame" in n:
        CAT[n] = ("DL_Comm", "FC")
    else:
        CAT[n] = ("DL_Process", "FC")

STOP = set("dl fc fb calc chk adjust sched assemble est logic".split())
print("候选 %d 个" % len(NAMES))
bad = []
for n in NAMES:
    ln = n.lower()
    core = ln.split("_dl_")[1] if "_dl_" in ln else ln
    exact = ln in exist
    subs = [e for e in exist if core in e and e != ln]
    hits = []
    for e in exist:
        pass
    cat, typ = CAT[n]
    bkt = bucket_of({"category": cat, "name": n, "function_tags": []})
    tag = "OK" if not exact and not subs else "HIT"
    if exact or subs:
        bad.append((n, exact, subs[:3]))
    print("%-34s %-28s %s  %s" % (n, cat, bkt, tag if tag == "OK" else "HIT exact=%s subs=%s" % (exact, subs[:3])))
print("\n撞名 %d 条:" % len(bad))
for b in bad:
    print("  ", b)

# 核心词级二次爆搜（≥6 字母的显著词）
print("\n=== 核心词级命中（仅列 >0 的）===")
for n in NAMES:
    ln = n.lower()
    toks = [t for t in re.split(r"[^a-z0-9]+", ln) if len(t) >= 6 and t not in STOP]
    msgs = []
    for t in toks:
        c = sum(1 for e in exist if t in e)
        if c:
            msgs.append("%s:%d" % (t, c))
    if msgs:
        print("%-34s %s" % (n, " ".join(msgs)))
