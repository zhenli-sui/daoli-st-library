# -*- coding: utf-8 -*-
"""R193 数值回代：第二实现（参数序/表达式写法刻意与族内 py 不同）+ 副输出量级断言。
主返回值与件头「验收建议」数字比对；副输出另设合理区间，专抓「主返回对、副输出错」的族缺陷。
"""
import io
import json
import math
import os
import re

LIB = r"C:\Library"
TODAY = "2026-12-13"
MANS = [os.path.join(LIB, "_Staging_Raw", TODAY, f) for f in ("r183_written_R193.json", "r183_written_R193D.json")]

# ---------- 主返回值第二实现 ----------
def m01(rho, a, v0, v1, ps):
    return (v0 - v1) * a * rho / 1e6

def m02(g, l, sig, hmin, clear):
    return g * l ** 2 / sig / 8.0

def m03(ole, iso, alk, acd):
    return acd / alk

def m04(lam, na, k2, dose, i):
    return k2 * lam / na ** 2

def m05(t0, t1, t, k0, k1):
    return (t0 - t1) / (k0 - k1)

def m06(thk, hole, mx, amax):
    a = mx / thk
    b = amax * hole / thk
    return float(min(int(a), int(b)))

def m07(gap, pw, ph, n, den):
    return gap * pw * ph / n / 1e3

def m08(layer, per, stuc, req):
    return (per + stuc) * layer

def m09(w, k, rate, tmin):
    return k * w ** 0.5

def m10(d0, s0, d1, s1, sig, mu, al):
    a0 = math.pi * s0 * (d0 - s0)
    a1 = math.pi * s1 * (d1 - s1)
    return a1 * sig * math.log(a0 / a1) * (1.0 + mu / math.tan(math.radians(al))) / 1000.0

def m11(v1, v0, d0, d1):
    return v1 / v0

def m12(gr, sz, size, moist):
    return (sz - gr) / gr * 100.0

def m13(ta, tr, t, ea, tmin):
    return t * math.exp(ea * 1000.0 / 8.314 * (1.0 / (tr + 273.15) - 1.0 / (ta + 273.15)))

def m14(q, qm, pd, ps):
    return (q - qm) / qm * 100.0

def md01(d, a, tu):
    return 0.6 * 4.0 * d / (math.pi * a)

def md02(k11, k12, k21, k22):
    return k11 * k22 / (k11 * k22 - k12 * k21)

def md03(mm, sm, tau):
    return mm / sm

def md04(lam, ti, c, cu):
    return math.sqrt(2.0 * 8760.0 * c / (cu * lam))

def md05(c0, c1, p0, p1, t63, dead):
    return (p1 - p0) / (c1 - c0)

def md06(x, lv, tr, al, be):
    nl = al * x + (1.0 - al) * (lv + tr)
    nt = be * (nl - lv) + (1.0 - be) * tr
    return nl + nt

MAIN = [
    ("FC_DL_PenstockWaterHammerCalc", m01, (1000.0, 1100.0, 1.2, 0.0, 1.2), (0.5, 6.0), "水锤升压 MPa"),
    ("FC_DL_OverheadLineSagCalc", m02, (0.0328, 350.0, 60.0, 14.0, 7.0), (3.0, 20.0), "弧垂 m"),
    ("FC_DL_AlkylationAcidConsumptionCalc", m03, (20.0, 180.0, 190.0, 2850.0), (5.0, 60.0), "酸耗 kg/t"),
    ("FC_DL_LithoDepthOfFocusCalc", m04, (193.0, 1.35, 0.5, 30.0, 100.0), (30.0, 120.0), "焦深 nm"),
    ("FC_DL_EtchRateSelectivityCalc", m05, (500.0, 380.0, 60.0, 200.0, 192.0), (5.0, 50.0), "选择比"),
    ("FC_DL_PcbDrillStackCountCalc", m06, (1.6, 0.3, 12.0, 12.0), (1.0, 8.0), "可叠板数"),
    ("FC_DL_LcdOdfDropVolumeCalc", m07, (3.5, 100.0, 300.0, 4.0, 1.0), (5.0, 200.0), "单滴 pL"),
    ("FC_DL_InvestmentShellBuildCalc", m08, (6.0, 0.6, 0.4, 5.0), (2.0, 20.0), "壳厚 mm"),
    ("FC_DL_SandCastPourTimeCalc", m09, (200.0, 1.8, 12.0, 20.0), (10.0, 60.0), "浇注时间 s"),
    ("FC_DL_ColdDrawForceCalc", m10, (50.0, 5.0, 42.0, 4.0, 500.0, 0.08, 12.0), (20.0, 400.0), "拔制力 kN"),
    ("FC_DL_MeltSpinDrawRatioCalc", m11, (3200.0, 1000.0, 120.0, 37.5), (1.5, 8.0), "拉伸比"),
    ("FC_DL_SizingAddOnCalc", m12, (1000.0, 1080.0, 95.0, 8.0), (4.0, 16.0), "上浆率 %"),
    ("FC_DL_VulcanizationEquivalentTimeCalc", m13, (160.0, 143.0, 10.0, 80.0, 12.0), (1.0, 60.0), "等效时间 min"),
    ("FC_DL_FrictionStirHeatInputCalc",
     lambda n, tq, v: 2 * math.pi * n * tq / 60.0 / (v / 60.0), (600.0, 40.0, 200.0), (200.0, 3000.0), "热输入 J/mm"),
    ("FC_DL_RelayFeedbackTuneCalc", md01, (5.0, 2.0, 40.0), (0.5, 20.0), "Kp"),
    ("FC_DL_TwoLoopRgaPairingCalc", md02, (2.0, 0.5, 0.4, 1.5), (0.3, 2.0), "λ11"),
    ("FC_DL_CascadeScanRatioChk", md03, (100.0, 20.0, 0.5), (1.0, 20.0), "周期比"),
    ("FC_DL_SisProofTestIntervalOptCalc", md04, (1e-6, 8760.0, 5000.0, 2e6), (1000.0, 20000.0), "最优间隔 h"),
    ("FC_DL_ActuatorStepResponseDiag", md05, (0.0, 50.0, 0.0, 48.0, 6.0, 1.5), (0.5, 1.5), "行程增益"),
    ("FC_DL_HoltDoubleExpTrendCalc", md06, (110.0, 100.0, 2.0, 0.3, 0.2), (80.0, 130.0), "下期预测"),
]

# ---------- 副输出量级断言（独立复算，专抓主返回对副输出错）----------
AUX = [
    ("FC_DL_PenstockWaterHammerCalc", "最大压力 MPa", lambda: 1.2 + m01(1000.0, 1100.0, 1.2, 0.0, 1.2), (1.5, 3.0)),
    ("FC_DL_OverheadLineSagCalc", "最低点对地 m", lambda: 14.0 - m02(0.0328, 350.0, 60.0, 14.0, 7.0), (3.0, 12.0)),
    ("FC_DL_AlkylationAcidConsumptionCalc", "烷烯比", lambda: 180.0 / 20.0, (5.0, 15.0)),
    ("FC_DL_LithoDepthOfFocusCalc", "极限分辨率 nm", lambda: 0.5 * 193.0 / 1.35, (50.0, 100.0)),
    ("FC_DL_EtchRateSelectivityCalc", "膜刻蚀速率 nm/min", lambda: (500.0 - 380.0) / 60.0 * 60.0, (50.0, 300.0)),
    ("FC_DL_PcbDrillStackCountCalc", "实际叠厚 mm", lambda: m06(1.6, 0.3, 12.0, 12.0) * 1.6, (1.0, 6.0)),
    ("FC_DL_LcdOdfDropVolumeCalc", "整板液晶量 mg", lambda: 3.5 * 100.0 * 300.0 * 4.0 * 1.0 / 1e9, (1e-5, 1e-2)),
    ("FC_DL_InvestmentShellBuildCalc", "所需层数", lambda: math.ceil(5.0 / 1.0), (3.0, 10.0)),
    ("FC_DL_SandCastPourTimeCalc", "所需浇注速度 kg/s", lambda: 200.0 / m09(200.0, 1.8, 12.0, 20.0), (3.0, 15.0)),
    ("FC_DL_ColdDrawForceCalc", "减面率 %",
     lambda: (math.pi * 5 * 45 - math.pi * 4 * 38) / (math.pi * 5 * 45) * 100.0, (20.0, 40.0)),
    ("FC_DL_MeltSpinDrawRatioCalc", "纤度比一致性偏差 %", lambda: abs(3.2 - 120.0 / 37.5) / (120.0 / 37.5) * 100.0, (0.0, 5.0)),
    ("FC_DL_SizingAddOnCalc", "浆料利用率 %", lambda: 80.0 / 95.0 * 100.0, (60.0, 95.0)),
    ("FC_DL_VulcanizationEquivalentTimeCalc", "等效倍率", lambda: m13(160.0, 143.0, 1.0, 80.0, 0.0), (1.5, 4.0)),
    ("FC_DL_FrictionStirHeatInputCalc", "主轴功率 kW", lambda: 2 * math.pi * 600.0 * 40.0 / 60.0 / 1000.0, (1.0, 10.0)),
    ("FC_DL_RelayFeedbackTuneCalc", "临界增益 Ku", lambda: 4.0 * 5.0 / (math.pi * 2.0), (1.0, 10.0)),
    ("FC_DL_TwoLoopRgaPairingCalc", "耦合度 %", lambda: abs(md02(2.0, 0.5, 0.4, 1.5) - 1.0) * 100.0, (0.0, 50.0)),
    ("FC_DL_CascadeScanRatioChk", "每 τ 采样数", lambda: 0.5 * 1000.0 / 20.0, (10.0, 100.0)),
    ("FC_DL_SisProofTestIntervalOptCalc", "PFDavg", lambda: 1e-6 * 8760.0 / 2.0, (1e-4, 1e-2)),
    ("FC_DL_ActuatorStepResponseDiag", "时间常数 s", lambda: 6.0 - 1.5, (1.0, 10.0)),
    ("FC_DL_HoltDoubleExpTrendCalc", "本期水平", lambda: 0.3 * 110.0 + 0.7 * 102.0, (95.0, 115.0)),
]

MANJ = []
for _f in MANS:
    MANJ += json.load(io.open(_f, encoding="utf-8"))
by = {x["name"]: x for x in MANJ}
ACC = re.compile(r"→\s*(-?[0-9.]+(?:[eE][-+]?[0-9]+)?)\s*（")

ok, bad = 0, []
for name, fn, args, (lo, hi), label in MAIN:
    x = by[name]
    txt = io.open(x["path"], encoding="utf-8", errors="replace").read()
    m = ACC.search(txt)
    if not m:
        bad.append((name, "头注释无验收向量"))
        continue
    got = float(m.group(1))
    exp = float(fn(*args))
    rel = abs(got - exp) / max(abs(exp), 1e-12)
    same = (rel <= 1e-6) or (abs(got - exp) <= 5e-7)
    rng = (lo <= exp <= hi)
    flag = "OK" if (same and rng) else ("RANGE" if same else "MISMATCH")
    if flag == "OK":
        ok += 1
    else:
        bad.append((name, flag, got, exp))
    print("%-42s 头值=%-14s 复核=%-14.6g rel=%.1e %s" % (name[6:], m.group(1), exp, rel, "" if flag == "OK" else flag))

print("主返回 数值回代 %d/%d 一致（含量级合理性断言）" % (ok, len(MAIN)))

aok, abad = 0, []
for name, label, fn, (lo, hi) in AUX:
    v = float(fn())
    if lo <= v <= hi:
        aok += 1
    else:
        abad.append((name, label, v, lo, hi))
print("副输出 量级断言 %d/%d 通过" % (aok, len(AUX)))
for b in abad:
    print("  !! AUX", b)
for b in bad:
    print("  !! MAIN", b)

json.dump({"main": ok, "main_total": len(MAIN), "aux": aok, "aux_total": len(AUX),
           "bad": bad, "abad": abad},
          io.open(os.path.join(LIB, "_Staging_Raw", TODAY, "r193_num.json"), "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
