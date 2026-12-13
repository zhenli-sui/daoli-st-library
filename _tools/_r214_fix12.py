# -*- coding: utf-8 -*-
"""R214 s12 补丁：6 件名改 FC_DL_*；熵件重构；FIR aux 闭式。"""
import io

P = r"C:\Library\_tools\_r214_s12.py"
s = io.open(P, encoding="utf-8").read()

for b in ("RailWheelWearRate", "PlatformScreenDoorForce", "RailThermalExpansion",
          "BallastTampingInterval", "MixerPowerPerVolume", "ConveyorSortThroughput"):
    s = s.replace('S("DV_%s"' % b, 'S("FC_DL_%s"' % b)
    s = s.replace('TAGS["DV_%s"]' % b, 'TAGS["FC_DL_%s"]' % b)

OLD_ENT = '''      [("rEntropy=0.0-(rDominantPct/100.0)*LN(rDominantPct/100.0)-(rBinCount-1.0)*((1.0-rDominantPct/100.0)/(rBinCount-1.0))*LN((1.0-rDominantPct/100.0)/(rBinCount-1.0))", "主导与均分两部分"),
       ("rEntropy=rEntropy/LN(2.0)", "自然对数折比特"),
       ("rMaxBits=LN(rBinCount)/LN(2.0)", "均匀分布上限")],
      "rNormPct",
      "(0.0-(rDominantPct/100.0)*LN(rDominantPct/100.0)-(rBinCount-1.0)*((1.0-rDominantPct/100.0)/(rBinCount-1.0))*LN((1.0-rDominantPct/100.0)/(rBinCount-1.0)))/LN(2.0)/(LN(rBinCount)/LN(2.0))*100.0",
      "rBinCount=8.0;rDominantPct=40.0",
      "rEntropy:0.5:0:10"
      "|rMaxBits:LN(rBinCount)/LN(2.0):0:10",'''
NEW_ENT = '''      [("rEntropy=(0.0-(rDominantPct/100.0)*LN(rDominantPct/100.0)-(rBinCount-1.0)*((1.0-rDominantPct/100.0)/(rBinCount-1.0))*LN((1.0-rDominantPct/100.0)/(rBinCount-1.0)))/LN(2.0)", "主导与均分两部分折比特"),
       ("rMaxBits=LN(rBinCount)/LN(2.0)", "均匀分布上限"),
       ("rNormPct=rEntropy/rMaxBits*100.0", "熵除上限")],
      "rNormPct",
      "(0.0-(rDominantPct/100.0)*LN(rDominantPct/100.0)-(rBinCount-1.0)*((1.0-rDominantPct/100.0)/(rBinCount-1.0))*LN((1.0-rDominantPct/100.0)/(rBinCount-1.0)))/LN(2.0)/(LN(rBinCount)/LN(2.0))*100.0",
      "rBinCount=8.0;rDominantPct=40.0",
      "rMaxBits:LN(rBinCount)/LN(2.0):0:10",'''
assert OLD_ENT in s, "ENT block not found"
s = s.replace(OLD_ENT, NEW_ENT)

s = s.replace("rTapsRound:CEIL(rTaps):0:500",
              "rTapsRound:CEIL((rAttenDb-8.0)*rSampleHz/(2.285*2.0*3.141592653589793*rTransitionHz)):0:500")
s = s.replace("rOrderEst:CEIL(rTaps)-1.0:0:500",
              "rOrderEst:CEIL((rAttenDb-8.0)*rSampleHz/(2.285*2.0*3.141592653589793*rTransitionHz))-1.0:0:500")
io.open(P, "w", encoding="utf-8").write(s)
print("s12 patched")
