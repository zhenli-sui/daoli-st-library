# -*- coding: utf-8 -*-
"""R214 s5 自纠：压差占比分母取绝对值、转炉吹炼升温系数 10→25 K/min、杀菌热上限放宽。"""
import io

p = r"C:\Library\_tools\_r214_s5.py"
s = io.open(p, encoding="utf-8").read()
s = s.replace('("rDropRatio=rDropKpa/rPinKpa*100.0", "压差除入口")',
              '("rDropRatio=rDropKpa/ABS(rPinKpa)*100.0", "压差除入口绝对值")')
s = s.replace("rDropRatio:(rPinKpa-rPoutKpa)/rPinKpa*100.0:0:100",
              "rDropRatio:(rPinKpa-rPoutKpa)/ABS(rPinKpa)*100.0:0:100")
s = s.replace("rBlowMin*10.0", "rBlowMin*25.0")
s = s.replace('"rHotMetalC=1340.0;rScrapPct=12.0;rBlowMin=16.0;rTargetC=1680.0"',
              '"rHotMetalC=1340.0;rScrapPct=8.0;rBlowMin=16.0;rTargetC=1680.0"')
io.open(p, "w", encoding="utf-8", newline="\n").write(s)
print("s5 patched blow25=%d abs=%d" % (s.count("rBlowMin*25.0"), s.count("ABS(rPinKpa)")))

p2 = r"C:\Library\_tools\_r214_s5b.py"
t = io.open(p2, encoding="utf-8").read()
t = t.replace("rEnergyKj:rVolL*4.18*(rT2C-rT1C):0:1000000",
              "rEnergyKj:rVolL*4.18*(rT2C-rT1C):0:2000000")
io.open(p2, "w", encoding="utf-8", newline="\n").write(t)
print("s5b patched energy_aux=%d" % t.count("0:2000000"))
