# -*- coding: utf-8 -*-
"""R214 s10 补丁 2：sec/aux 剩余中间量引用改闭式。"""
import io

P = r"C:\Library\_tools\_r214_s10.py"
s = io.open(P, encoding="utf-8").read()
REP = [
 ("      \"rHeatKjPerKg*(1.0/4.1868)\",",
  "      \"rCoalTPH*rLhvKjPerKg/(rClinkerTPH*4.1868)\","),
 ("      \"rRecoveredKjPerKg*100.0/(0.79*rDropK)\",",
  "      \"(rRecoveredKw*3600.0/rClinkerTPH/1000.0)*100.0/(0.79*(rHotClinkerC-rColdClinkerC))\","),
 ("      \"rSteelTPH/60.0/rMassPerM\",",
  "      \"rSteelTPH/60.0/((rThkMm/1000.0*rWidthMm/1000.0)*7.6)\","),
 ("rShaftTorqueNm:rTorqueNm*rGearRatio",
  "rShaftTorqueNm:9550.0*rPowerKw/rSpeedRpm*rGearRatio"),
 ("rBatchesPerDay:1440.0/rCycleMin",
  "rBatchesPerDay:1440.0/(rHeatMin+rHoldMin+rCoolMin+rLoadMin)"),
]
n = 0
for a, b in REP:
    if a in s:
        s = s.replace(a, b)
        n += 1
    else:
        print("MISS:", a[:60])
io.open(P, "w", encoding="utf-8").write(s)
print("s10 patch2", n, "/", len(REP))
