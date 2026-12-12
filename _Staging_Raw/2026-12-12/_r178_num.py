# -*- coding: utf-8 -*-
"""R178 数值回代：用 Python 独立复现每件算法，核验件内验收向量是否与实算一致。"""
import math

def rep(name, got, expect, tol=0.05):
    ok = abs(got - expect) <= max(tol, abs(expect) * tol)
    print("%-42s 实算=%12.4f  件内标注=%12.4f  %s" % (name, got, expect, "OK" if ok else ">>> MISMATCH"))
    return ok

bad = 0

# 1 苛化率
v = 100 * (95/40) / ((95/40) + (18/106))
bad += not rep("SodaAshCausticizingEffCalc", v, 89.3)

# 3 石灰窑 CO2
dil = 32.0 * (1 + 1.5/100*4.76)
v = min(100, max(0, 100*dil/43.97))
bad += not rep("SodaAshLimeKilnCO2RatioCalc", v, 87.0)

# 5 回流比
v = 30/12
bad += not rep("AceticAcidColumnRefluxCalc", v, 2.5)

# 7 水蒸气比
v = 1400/1000
bad += not rep("StyreneDehydroSteamRatioCalc", v, 1.40)

# 8 TBC
tf = 2 ** ((25-25)/10); df = 1 + 30/180
bad += not rep("StyreneInhibitorTBCChk.min@25C", 10*tf*df, 10.0)
tf2 = 2 ** ((32-25)/10); df2 = 1 + 60/180
bad += not rep("StyreneInhibitorTBCChk.min@32C", 10*tf2*df2, 15.6)

# 9 熔指归一
fac = 1.04 ** (-5); v = 8.0*fac
dev = (v-8.0)/8.0*100
bad += not rep("PolystyreneMeltIndexCalc.norm", v, 6.58)
bad += not rep("PolystyreneMeltIndexCalc.dev%", dev, -17.8)

# 10 氢化效率
bad += not rep("H2O2AnthraquinoneSolChk.eff", 100*90/(110+90), 45.0)

# 11 萃取效率
bad += not rep("H2O2ExtractionPurityCalc.eff", 100*(8.0-0.6)/8.0, 92.5)
ratio = 20/25
bad += not rep("H2O2ExtractionPurityCalc.prod", min(70, 8.0+(8.0-0.6)/ratio), 17.25)

# 12 稳定剂加量
fe = 1 + 150/100*0.30; cu = 1 + 20/100*0.50; gain = min(5, max(1, fe*cu))
v = 5.0*1000*200/1e6*gain
bad += not rep("H2O2StabilizerDoseCalc", v, 1.35)

# 13 氯氢比
mh = 3.2*0.99/2.016; mc = 100/70.906
bad += not rep("HClSynthesisClH2RatioChk", mh/mc, 1.12)
mh2 = 2.8*0.99/2.016
bad += not rep("HClSynthesisClH2RatioChk.low", mh2/mc, 0.98)

# 14 吸收塔浓度
v = 20 + (100-20)*0.92*0.32
bad += not rep("HClAbsorptionStrengthCalc(cap31)", min(31, v), 31.0)

# 17 泄漏率
v = 100*0.3/35/1.0
bad += not rep("H2StationLeakRateCalc", v, 0.857)

# 20 透析液电导（37°C 补偿到 25°C）
for meas, exp in ((15.0, 13.94), (16.2, 15.05)):
    v = meas / (1 + 0.02*(37-25))
    bad += not rep("HemoDialysisCondChk(%s)" % meas, v, exp)

# 21 超滤率
bad += not rep("HemoDialysisUfRateCalc", 2000/240*60, 500.0)
bad += not rep("HemoDialysisUfRateCalc.lim70", 13*70, 910.0)

# 22 流量比
bad += not rep("HemoDialysisFlowBalanceChk", 500/300, 1.667)

# 23 坯料温度裕度
bad += not rep("ForgingBilletTempWindowChk.margin", min(1250-1200, 1200-1150), 50.0)

# 24 模具寿命
hf = 1.0; tf = 1.0
eff = 50000*hf*tf; remain = 100*(eff-30000)/eff
bad += not rep("ForgingDieWearLifeCalc", remain, 34.0)
hf2 = 1.0; tf2 = 1 - (1230-1200)/20*0.05
eff2 = 50000*hf2*tf2; remain2 = max(0, 100*(eff2-46000)/eff2)
bad += not rep("ForgingDieWearLifeCalc.hot", remain2, 4.0)

# 25 压机利用率
ecc = 30/800
der = 0 if ecc <= 0.05 else (ecc-0.05)/0.05*0.10
v = 100*18/(20*(1-der))
bad += not rep("ForgingPressLoadUtilCalc", v, 92.8)
ecc2 = 60/800
der2 = (ecc2-0.05)/0.05*0.10
v2 = 100*19.5/(20*(1-der2))
bad += not rep("ForgingPressLoadUtilCalc.ecc", v2, 103.7)

# 26 切缝宽度
v = 0.12*math.sqrt(3000/(2000*3.0))
bad += not rep("LaserCutKerfWidthCalc", v, 0.27)

# 27 热输入
bad += not rep("LaserWeldHeatInputCalc", 2000*0.4/(1500/60), 32.0)

# 29 J1939 包数
bad += not rep("SAEJ1939TransportProtoChk.pk", (20+6)//7, 3.0)

# 35 Modbus 间隔
char_ms = 11*1000/9600
bad += not rep("ModbusRtuFrameGapChk", 3.5*char_ms, 3.646)

# 36 CUSUM 10 轮累积
s = 0.0
for _ in range(10):
    s = max(0.0, s + (11.2-10.0) - 0.5)
bad += not rep("DiagCusumDriftChk.sum10", s, 7.0)

# 37 EWMA 控制限
lam = 0.2
lim = 3*1.0*math.sqrt(lam/(2-lam))
z = lam*13 + (1-lam)*10
bad += not rep("DiagEwmaControlChk.limit", lim, 1.342)
bad += not rep("DiagEwmaControlChk.z", z, 10.6)

# 38 Grubbs
xs = [10, 10.2, 10.1, 15, 10.3]
m = sum(xs)/len(xs); var = sum((x-m)**2 for x in xs)/(len(xs)-1)
bad += not rep("DiagGrubbsOutlierChk.G", max(abs(x-m) for x in xs)/math.sqrt(var), 1.63)

# 39 Hampel MAD
w = [10, 10.1, 10.2, 10.1, 10.0]
med = sorted(w)[2]; devs = sorted(abs(x-med) for x in w)
bad += not rep("DiagHampelFilterChk.mad", devs[2], 0.1)
bad += not rep("DiagHampelFilterChk.thr", 3*1.4826*devs[2], 0.4448)

# 40 双传感器
bad += not rep("DiagSensorDriftDualChk.diff", 51.0-50.0, 1.0)

print("\n不一致项数量 =", bad)
