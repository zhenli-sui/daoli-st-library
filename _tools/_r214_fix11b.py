# -*- coding: utf-8 -*-
"""R214 s11 补丁 2：sec/aux 两处闭式化。"""
import io

P = r"C:\Library\_tools\_r214_s11.py"
s = io.open(P, encoding="utf-8").read()
REP = [
 ("rSteamTPY:rLossKgPerH*rHoursPerYear/1000.0",
  "rSteamTPY:0.4*rOrificeMm*rOrificeMm*rPressBar*rHoursPerYear/1000.0"),
 ("rCyclesPerDay:1440.0/rCycleMin",
  "rCyclesPerDay:1440.0/(rFillMin+rPressMin+rBlowMin+rOpenMin)"),
 ("rThroughputTPD:rCakeT*1440.0/rCycleMin",
  "rThroughputTPD:rCakeT*1440.0/(rFillMin+rPressMin+rBlowMin+rOpenMin)"),
]
n = 0
for a, b in REP:
    if a in s:
        s = s.replace(a, b)
        n += 1
    else:
        print("MISS:", a[:50])
io.open(P, "w", encoding="utf-8").write(s)
print("s11 patch2", n, "/", len(REP))
