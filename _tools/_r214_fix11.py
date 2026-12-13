# -*- coding: utf-8 -*-
"""R214 s11 补丁：pool4 来源件名统一回 FC_DL_* 前缀（与池内登记名一致）。"""
import io

P = r"C:\Library\_tools\_r214_s11.py"
s = io.open(P, encoding="utf-8").read()
NAMES = ["TunnelVentilationDemand", "RocketThrustCoeff", "AirfoilLiftSlope", "EngineBypassRatio",
         "EsterificationConversion", "ScrubberAbsorptionEff", "PSVReliefCapacity", "WindTurbineCpPower",
         "ChpHeatToPowerRatio", "PipeNetworkLeakRate", "PumpStationCycleCount", "SludgeAgeSRT",
         "MembraneFluxDecline", "StormwaterRetentionVolume", "OdorDilutionRatio", "FireWaterDemandFlow",
         "SprinklerCoverageArea", "SmokeExhaustRate", "ChillerPartLoadValue", "BoilerMakeupWater",
         "DuctStaticBalance", "WeldingHeatInputKj"]
n = 0
for b in NAMES:
    for a in ('S("PR_%s"' % b, 'TAGS["PR_%s"]' % b):
        c = a.replace('"PR_%s"' % b, '"FC_DL_%s"' % b)
        if a in s:
            s = s.replace(a, c)
            n += 1
io.open(P, "w", encoding="utf-8").write(s)
print("s11 renamed", n, "of", len(NAMES) * 2)
