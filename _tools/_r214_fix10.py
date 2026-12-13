# -*- coding: utf-8 -*-
"""R214 s10 补丁：aux 全改闭式（只引输入量）。"""
import io

P = r"C:\Library\_tools\_r214_s10.py"
s = io.open(P, encoding="utf-8").read()

REP = [
 ("rLoadPct:rTonsPerDay/rCapTPD*100.0",
  "rLoadPct:(rLehrWidthM*rBeltSpeedMPerMin*rGlassThkMm/1000.0*2.5*1440.0)/rCapTPD*100.0"),
 ("rTolUsePct:ABS(rDevPct)/rTolPct*100.0",
  "rTolUsePct:ABS((rMeasThkMm-rNomThkMm)/rNomThkMm*100.0)/rTolPct*100.0"),
 ("rHeatKj:rMoldKg*0.46*rDropK",
  "rHeatKj:rMoldKg*0.46*(rInC-rOutC)"),
 ("rPressSharePct:rFills*rPressS/rCycleS*100.0",
  "rPressSharePct:rFills*rPressS/(rFills*rPressS+rEjectS)*100.0"),
 ("rVsTargetPct:rKcalPerKg/rTargetKcal*100.0",
  "rVsTargetPct:(rCoalTPH*rLhvKjPerKg/rClinkerTPH/4.1868)/rTargetKcal*100.0"),
 ("rHoldC:rArriveC-rRateKPerMin*rHoldMin",
  "rHoldC:rArriveC-(rTapC-rArriveC)/rTransitMin*rHoldMin"),
 ("rMassPerM:rSectionM2*7.6",
  "rMassPerM:(rThkMm/1000.0*rWidthMm/1000.0)*7.6"),
 ("rEvapLoadPct:rWaterKgPerH/rRatedKgPerH*100.0",
  "rEvapLoadPct:(rWetKgPerH-rWetKgPerH*(1.0-rInMoistPct/100.0))/rRatedKgPerH*100.0"),
 ("rSlipPct:100.0-rOverallPct",
  "rSlipPct:100.0-(1.0-EXP(LN(1.0-rStageEffPct/100.0)*rStages))*100.0"),
 ("rTorqueUsePct:rShaftTorqueNm/rDesignNm*100.0",
  "rTorqueUsePct:9550.0*rPowerKw/rSpeedRpm*rGearRatio/rDesignNm*100.0"),
 ("rSolutionKgPerH:rChemKgPerH/(rConcPct/100.0)",
  "rSolutionKgPerH:rPulpTPD*rDoseKgPerT/24.0/(rConcPct/100.0)"),
 ("rLossTPH:rSteamTPH-rCondTPH",
  "rLossTPH:rSteamTPH-rSteamTPH*rCondReturnPct/100.0"),
 ("rBulkCm3PerG:1000.0/rDensityKgPerM3",
  "rBulkCm3PerG:1000.0/(rGrammageGsm/(rThkUm/1000.0))"),
 ("rHardnessPct:rDensityKgPerM3/800.0*100.0",
  "rHardnessPct:(rGrammageGsm/(rThkUm/1000.0))/800.0*100.0"),
 ("rDevPct:rSpreadK/rAvgC*100.0",
  "rDevPct:(MAX(MAX(rZone1C,rZone2C),rZone3C)-MIN(MIN(rZone1C,rZone2C),rZone3C))/((rZone1C+rZone2C+rZone3C)/3.0)*100.0"),
 ("rWearPerKcUm:rWearUm/(rCycles/1000.0)",
  "rWearPerKcUm:(rNomMm-rMeasMm)*1000.0/(rCycles/1000.0)"),
 ("rLifeUsePct:rWearUm/200.0*100.0",
  "rLifeUsePct:((rNomMm-rMeasMm)*1000.0)/200.0*100.0"),
 ("rEvapSharePct:rEvapKg/rBatchKg*100.0",
  "rEvapSharePct:rBatchKg*(rMoistInPct-rMoistOutPct)/100.0/rBatchKg*100.0"),
 ("rGapPct:rRatioPct-rTargetPct",
  "rGapPct:rBinderKg/rPowderKg*100.0-rTargetPct"),
 ("rHoldSharePct:rHoldMin/rCycleMin*100.0",
  "rHoldSharePct:rHoldMin/(rHeatMin+rHoldMin+rCoolMin+rLoadMin)*100.0"),
 ("rRetainedPct:100.0-rExhaustPct",
  "rRetainedPct:100.0-(rInGPerL-rOutGPerL)/rInGPerL*100.0"),
 ("rVsTargetPct:rExhaustPct/90.0*100.0",
  "rVsTargetPct:((rInGPerL-rOutGPerL)/rInGPerL*100.0)/90.0*100.0"),
 ("rGasSavedNm3PerH:rRecoveredKw*3600.0/35000.0",
  "rGasSavedNm3PerH:(rExhaustNm3PerH*1.3*(rExhaustC-rAmbC)*rRecoverPct/100.0/3600.0)*3600.0/35000.0"),
 ("rDensityPct:rWeftPer10Cm/rTargetPer10Cm*100.0",
  "rDensityPct:(rPickCount/(rFabricWidthCm/10.0))/rTargetPer10Cm*100.0"),
 ("rPickSpacingMm:1000.0/rWeftPer10Cm",
  "rPickSpacingMm:1000.0/(rPickCount/(rFabricWidthCm/10.0))"),
 ("rLossPct:100.0-rEffPct",
  "rLossPct:100.0-rSteamTPH*1000.0*(rSteamKjPerKg-rFeedKjPerKg)*100.0/(rFuelTPH*1000.0*rLhvKjPerKg)"),
 ("rNetEffPct:3600.0/rHeatRateKjPerKwh*100.0",
  "rNetEffPct:3600.0/(rSteamTPH*rEnthalpyDropKjPerKg/rPowerMw)*100.0"),
 ("rLossKjPerKg:rMarginKpa*35.0",
  "rLossKjPerKg:(rMeasPressKpa-rSatPressKpa)*35.0"),
]

n = 0
for a, b in REP:
    if a in s:
        s = s.replace(a, b)
        n += 1
    else:
        print("MISS:", a[:60])
io.open(P, "w", encoding="utf-8").write(s)
print("s10 patched", n, "/", len(REP))
