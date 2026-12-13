# -*- coding: utf-8 -*-
"""R202 数值回代复核：第二实现（代数排列不同）+ 副输出量级断言。

用法: python _r202_verify.py [--verbose]
"""
import io, math, os, sys, json
sys.path.insert(0, r"C:\Library\_tools")
import _r202_fam as FM
import _r202_items as IT

PI = 3.14159265


def _g(v, name):
    return dict(g=9.80665, pi=PI, math=math, abs=abs, max=max, min=min, float=float, **v)


# 第二实现：每条都用与 body 不同的代数排列
SEC = {
    "FC_DL_BagasseFiberBalance": lambda v: dict(
        rBagasse=(v["rCane"] * (v["rFiberCane"] / 100.0) * (1.0 - v["rFiberLoss"] / 100.0)
                  / (v["rFiberBagasse"] / 100.0)),
        rFiberIn=v["rCane"] * (v["rFiberCane"] / 100.0)),
    "FC_DL_YeastPitchingRate": lambda v: dict(
        rPitch=(v["rTargetConc"] * 1e6 * v["rWortVolume"] * 1e5) / (v["rSlurryConc"] * 1e12),
        rCells=(v["rTargetConc"] * 1e6 * v["rWortVolume"] * 1e5) / 1e12),
    "FC_DL_PsaOxygenRecovery": lambda v: dict(
        rRecovery=(v["rProductFlow"] * (v["rPurity"] / 100.0)) / (v["rFeedFlow"] * 0.21) * 100.0,
        rO2Product=v["rProductFlow"] * (v["rPurity"] / 100.0)),
    "FC_DL_H2StationStorageCapacity": lambda v: dict(
        rUsableKg=((v["rBankVolume"] * 1e-3) * ((v["rPStart"] - v["rPEnd"]) * 1e6) / (8.314 * v["rTempK"])) * 0.002016,
        rFillCount=((v["rBankVolume"] * 1e-3) * ((v["rPStart"] - v["rPEnd"]) * 1e6) / (8.314 * v["rTempK"])) * 0.002016 / v["rFillPerVehicle"]),
    "FC_DL_EsrMeltRate": lambda v: dict(
        rMeltRate=(v["rVoltage"] * v["rCurrent"] * 3600.0) * (v["rEff"] / 100.0) / v["rMeltHeat"],
        rPowerKW=v["rVoltage"] * v["rCurrent"]),
    "FC_DL_RhDecarbCycleTime": lambda v: dict(
        rTime=math.log((v["rC0"] - v["rCeq"]) / (v["rCt"] - v["rCeq"])) * v["rVol"] / v["rCirc"],
        rPasses=math.log((v["rC0"] - v["rCeq"]) / (v["rCt"] - v["rCeq"]))),
    "FC_DL_TurbineExtractionFlow": lambda v: dict(
        rExtract=v["rFwFlow"] * (v["rHfwOut"] - v["rHfwIn"]) / (v["rHstm"] - v["rHdrn"]),
        rHeatKW=v["rFwFlow"] / 3.6 * (v["rHfwOut"] - v["rHfwIn"])),
    "FC_DL_ArcSuppressionCoilTuning": lambda v: dict(
        rCompPct=((v["rUPhase"] * 1000.0 / (2.0 * PI * v["rFreq"] * v["rInduct"])) / v["rIC"] - 1.0) * 100.0,
        rCoilCurrent=v["rUPhase"] * 1000.0 / (2.0 * PI * v["rFreq"] * v["rInduct"])),
    "FC_DL_GroundGridResistance": lambda v: dict(
        rRes=v["rRho"] * (0.25 * math.sqrt(PI / v["rArea"]) + 1.0 / v["rCondLen"]),
        rEquivDia=math.sqrt(4.0 * v["rArea"] / PI)),
    "FC_DL_BoosterPumpPressureSetpoint": lambda v: dict(
        rSetKPa=v["rDemandKPa"] + v["rStaticHeight"] * 9.80665 + (v["rPipeLossKPa"] + v["rMarginKPa"]),
        rSetMPa=(v["rDemandKPa"] + v["rStaticHeight"] * 9.80665 + v["rPipeLossKPa"] + v["rMarginKPa"]) / 1000.0),
    "FC_DL_WaterLossIndex": lambda v: dict(
        rLossPct=100.0 * (1.0 - v["rBilled"] / v["rSupply"]),
        rILI=100.0 * (1.0 - v["rBilled"] / v["rSupply"]) / v["rUARL"]),
    "FC_DL_CmpPrestonRemovalRate": lambda v: dict(
        rMrr=v["rK"] * v["rVelocity"] * (v["rPressure"] * 1e3),
        rRemoved=v["rK"] * v["rVelocity"] * (v["rPressure"] * 1e3) * v["rTimeMin"]),
    "FC_DL_RockWoolMeltEnergy": lambda v: dict(
        rEnergyKWh=((v["rCp"] * (v["rTmelt"] - v["rTin"]) + v["rLatent"]) * 100.0 / v["rEff"]) * 1000.0 / 3600.0,
        rGasPerT=((v["rCp"] * (v["rTmelt"] - v["rTin"]) + v["rLatent"]) * 100.0 / v["rEff"]) * 1000.0 / 35600.0),
    "FC_DL_CombineHarvesterLossRate": lambda v: dict(
        rLossTotalPct=100.0 * (v["rThreshLoss"] + v["rHeaderLoss"]) / v["rFeedRate"],
        rThreshPct=100.0 * v["rThreshLoss"] / v["rFeedRate"]),
    "FC_DL_OnlineLeastSquaresSlope": lambda v: dict(
        rSlope=(v["rSxy"] - v["rSx"] * v["rSy"] / v["rN"]) / (v["rSxx"] - v["rSx"] * v["rSx"] / v["rN"]),
        rIntercept=(v["rSy"] - ((v["rSxy"] - v["rSx"] * v["rSy"] / v["rN"])
                                / (v["rSxx"] - v["rSx"] * v["rSx"] / v["rN"])) * v["rSx"]) / v["rN"]),
    "FC_DL_DebounceStableTime": lambda v: dict(
        rStableMs=-v["rTauMs"] * math.log1p(-v["rThreshPct"] / 100.0),
        rScanCount=float(math.ceil(-v["rTauMs"] * math.log1p(-v["rThreshPct"] / 100.0) / 10.0))),
    "FC_DL_WatchdogHeartbeatTimeout": lambda v: dict(
        rTimeoutMs=v["rPeriodMs"] * ((1.0 + v["rMissAllowed"]) + v["rJitterPct"] / 100.0),
        rMarginMs=v["rPeriodMs"] * v["rJitterPct"] / 100.0),
    "FC_DL_PeakHoldDecayRate": lambda v: dict(
        rStepDrop=(v["rPeak"] - v["rNow"]) / v["rTauS"] * (v["rDtMs"] / 1000.0),
        rSettleS=v["rTauS"] * math.log((v["rPeak"] - v["rNow"]) / (v["rPeak"] * 0.02))),
    "FC_DL_MatrixDet3": lambda v: dict(
        rDet=(v["rA11"] * v["rA22"] * v["rA33"] + v["rA12"] * v["rA23"] * v["rA31"]
              + v["rA13"] * v["rA21"] * v["rA32"] - v["rA13"] * v["rA22"] * v["rA31"]
              - v["rA11"] * v["rA23"] * v["rA32"] - v["rA12"] * v["rA21"] * v["rA33"]),
        rScale=sum(abs(v[k]) for k in ("rA11", "rA12", "rA13", "rA21", "rA22", "rA23",
                                      "rA31", "rA32", "rA33"))),
    "FC_DL_RungeKutta4Step": lambda v: dict(
        rX1=v["rX0"] + v["rDt"] * (v["rK1"] + 2.0 * (v["rK2"] + v["rK3"]) + v["rK4"]) / 6.0,
        rGain=v["rDt"] / 6.0),
}

MAIN = {
    "FC_DL_BagasseFiberBalance": "rBagasse", "FC_DL_YeastPitchingRate": "rPitch",
    "FC_DL_PsaOxygenRecovery": "rRecovery", "FC_DL_H2StationStorageCapacity": "rUsableKg",
    "FC_DL_EsrMeltRate": "rMeltRate", "FC_DL_RhDecarbCycleTime": "rTime",
    "FC_DL_TurbineExtractionFlow": "rExtract", "FC_DL_ArcSuppressionCoilTuning": "rCompPct",
    "FC_DL_GroundGridResistance": "rRes", "FC_DL_BoosterPumpPressureSetpoint": "rSetKPa",
    "FC_DL_WaterLossIndex": "rLossPct", "FC_DL_CmpPrestonRemovalRate": "rMrr",
    "FC_DL_RockWoolMeltEnergy": "rEnergyKWh", "FC_DL_CombineHarvesterLossRate": "rLossTotalPct",
    "FC_DL_OnlineLeastSquaresSlope": "rSlope", "FC_DL_DebounceStableTime": "rStableMs",
    "FC_DL_WatchdogHeartbeatTimeout": "rTimeoutMs", "FC_DL_PeakHoldDecayRate": "rStepDrop",
    "FC_DL_MatrixDet3": "rDet", "FC_DL_RungeKutta4Step": "rX1",
}


def rel(a, b):
    d = max(abs(a), abs(b))
    return 0.0 if d < 1e-12 else abs(a - b) / d


def main():
    verbose = "--verbose" in sys.argv
    ok_main = ok_aux = 0
    aux_total = 0
    worst = 0.0
    worst_name = ""
    fails = []
    for it in IT.ITEMS:
        fam, nm, vals = it[0], it[1], it[6]
        f = FM.FAMS[fam]
        ns = dict(vals)
        ns.update(math=math, abs=abs, __import__=__import__)
        v1 = eval(f["py"], {"__builtins__": {}}, ns)
        sec = SEC[nm](vals)
        v2 = sec[MAIN[nm]]
        r = rel(v1, v2)
        if r > worst:
            worst, worst_name = r, nm
        if r <= 1e-9:
            ok_main += 1
        else:
            fails.append("主值不一致 %-32s py=%.10g sec=%.10g rel=%.2e" % (nm, v1, v2, r))
        ns2 = dict(vals)
        ns2.update(sec)
        ns2.update(math=math, abs=abs)
        auxs = IT.AUX.get(nm, [])
        bad = 0
        for expr, lo, hi, label in auxs:
            aux_total += 1
            try:
                val = eval(expr, {"__builtins__": {}}, ns2)
            except Exception as e:  # noqa
                fails.append("副输出求值失败 %-32s %s : %s" % (nm, label, e))
                bad += 1
                continue
            if not (lo <= val <= hi):
                fails.append("副输出越界 %-32s %-14s=%.6g 带[%g,%g]" % (nm, label, val, lo, hi))
                bad += 1
            elif verbose:
                print("   ok %-32s %-14s=%.6g" % (nm, label, val))
        if bad == 0:
            ok_aux += 1
    print("主值回代 %d/%d（最大相对差 %.1e @ %s）" % (ok_main, len(IT.ITEMS), worst, worst_name))
    print("副输出断言：%d 项 / %d 件全覆盖 %d/%d" % (aux_total, len(IT.ITEMS), ok_aux, len(IT.ITEMS)))
    for x in fails:
        print("  !!", x)
    return 0 if (ok_main == len(IT.ITEMS) and not fails) else 1


if __name__ == "__main__":
    sys.exit(main())
