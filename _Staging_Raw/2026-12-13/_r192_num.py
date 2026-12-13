# -*- coding: utf-8 -*-
"""R192 数值回代：第二实现（参数序与表达式写法刻意与族内 py 不同）+ 量级合理性断言。
件头「验收建议」里的数字必须是 emit 由 py 算出的，这里独立复算并与件头值比对。
"""
import io
import json
import math
import os
import re

LIB = r"C:\Library"
TODAY = "2026-12-13"

# ---------- 第二实现（逐件独立写，避免与族内 py 同构失明） ----------
def v01(feed, resid, tf, tau):
    return (feed - resid) / feed * 100.0

def v02(feed, wax, oilwax, solv, area):
    return 100.0 * wax / feed

def v03(feed, prod, solv, loss):
    return 100.0 * prod / feed

def v04(g, p, rho):
    return p / (g * rho / 1000.0)

def v05(bog, hv, cpl, dtsub):
    return bog * hv / cpl / dtsub

def v06(vol, c, sugar, t):
    return vol * c / 1000.0

def v07(ore, tio2, acid, pig):
    return acid / ore

def v08(f, d, fine, area):
    return 100.0 * d / (f * fine / 100.0)

def v09(q, lhv, pcs, w):
    return q * lhv / (pcs * w)

def v10(p, cons, final, sr):
    return p * final / 100.0 / (cons / 100.0) - p

def v11(feed, clean, r1, r2, mag):
    return (r2 - r1) * 0.5

def v12(starch, conv, fer, eth):
    return 100.0 * eth / (starch * 0.568 * conv / 100.0 * fer / 100.0)

def v13(ms, pur, pc, pm):
    return ms * (pur - pm) / (pc - pm)

def v14(flake, oil, mealoil, solv):
    return flake * (1.0 - oil / 100.0) / (1.0 - mealoil / 100.0)

def v15(kp, t, l, kpm, tm, lm, imax):
    a = (kpm - kp) / kp * 100.0
    b = (tm - t) / t * 100.0
    c = (lm - l) / l * 100.0
    return (abs(a) + abs(b) + abs(c)) / 3.0

def v16(enc, pitch, ratio, v):
    return pitch / (enc * ratio)

def v17(x1, y1, w1, x2, y2, w2, x3, y3, w3):
    sw = w1 + w2 + w3
    swx = w1 * x1 + w2 * x2 + w3 * x3
    swy = w1 * y1 + w2 * y2 + w3 * y3
    swxx = w1 * x1 * x1 + w2 * x2 * x2 + w3 * x3 * x3
    swxy = w1 * x1 * y1 + w2 * x2 * y2 + w3 * x3 * y3
    return (sw * swxy - swx * swy) / (sw * swxx - swx * swx)

def v18(fclk, baud, t1, t2, sjw):
    return fclk * 1000000.0 / (baud * 1000.0 * (1 + t1 + t2))

def v19(baud, slaves, nbytes, tsdr):
    tbit = 1000.0 / baud
    tsl = 300.0 * tbit + tsdr * tbit
    return slaves * (tsl + nbytes * 11.0 * tbit) / 1000.0

def v20(umax, umin, uavg, rmax):
    return (umax - umin) / uavg * 100.0

CASES = [
    ("FC_DL_VisbreakerConversionCalc", v01, (100.0, 72.0, 495.0, 1800.0), (10.0, 60.0), "转化率 %"),
    ("FC_DL_KetoneDewaxingWaxYieldCalc", v02, (25.0, 3.5, 8.0, 60.0, 80.0), (3.0, 40.0), "蜡收率 %"),
    ("FC_DL_FurfuralRefiningYieldCalc", v03, (80.0, 72.0, 160.0, 120.0), (60.0, 99.0), "精制油收率 %"),
    ("FC_DL_LngLiquefactionSpecificPowerCalc", v04, (100000.0, 35000.0, 0.72), (200.0, 800.0), "比功耗 kWh/t"),
    ("FC_DL_BogReliquefierLngFlowCalc", v05, (3000.0, 510.0, 3.5, 10.0), (1000.0, 100000.0), "LNG 用量 kg/h"),
    ("FC_DL_LysineFermentAcidYieldCalc", v06, (200.0, 150.0, 60.0, 60.0), (5.0, 60.0), "产酸 t"),
    ("FC_DL_SulfateTio2DigestionYieldCalc", v07, (100.0, 46.0, 160.0, 41.0), (1.2, 2.2), "酸矿比 t/t"),
    ("FC_DL_CrushingScreeningEfficiencyCalc", v08, (100.0, 36.0, 40.0, 20.0), (50.0, 100.0), "筛分效率 %"),
    ("FC_DL_ShaleBrickTunnelKilnHeatCalc", v09, (800.0, 35000.0, 6000.0, 2.5), (800.0, 4000.0), "kJ/kg"),
    ("FC_DL_TissuePaperDryingSteamCalc", v10, (100.0, 45.0, 94.0, 1.35), (50.0, 200.0), "蒸发 t/d"),
    ("FC_DL_DenseMediumCoalEpCalc", v11, (300.0, 195.0, 1450.0, 1530.0, 750.0), (20.0, 120.0), "Ep kg/m3"),
    ("FC_DL_CassavaEthanolConversionCalc", v12, (100.0, 98.0, 92.0, 48.0), (80.0, 100.0), "收率 %"),
    ("FC_DL_GlucoseCrystallizationYieldCalc", v13, (100.0, 90.0, 99.5, 75.0), (20.0, 90.0), "结晶 t"),
    ("FC_DL_OilseedExtractionMealResidualCalc", v14, (100.0, 20.0, 0.8, 140.0), (50.0, 95.0), "粕 t/h"),
    ("FC_DL_PredictorParamMismatchIdxCalc", v15, (2.0, 30.0, 5.0, 2.2, 33.0, 5.5, 20.0), (0.0, 50.0), "失配指数 %"),
    ("FC_DL_ServoPulseEqFreqCalc", v16, (10000.0, 10.0, 1.0, 300.0), (1e-5, 1e-1), "mm/pulse"),
    ("FC_DL_WeightedLinearFitCalc", v17, (1.0, 2.1, 1.0, 2.0, 3.9, 1.0, 3.0, 6.2, 1.0), (1.0, 3.5), "斜率"),
    ("FC_DL_Can_BitTimingSamplePointCalc", v18, (40.0, 500.0, 15, 4, 3), (1.0, 1024.0), "预分频"),
    ("FC_DL_ProfibusDpSerialSlotTimeCalc", v19, (500.0, 20, 10, 11.0), (1.0, 80.0), "循环 ms"),
    ("FC_DL_DiagDcBusRippleChk", v20, (620.0, 540.0, 580.0, 10.0), (0.0, 40.0), "纹波率 %"),
]

MAN = json.load(io.open(os.path.join(LIB, "_Staging_Raw", TODAY, "r183_written_R192C.json"), encoding="utf-8"))
MAN += json.load(io.open(os.path.join(LIB, "_Staging_Raw", TODAY, "r183_written_R192D.json"), encoding="utf-8"))
ACC = re.compile(r"→\s*(-?[0-9.]+(?:[eE][-+]?[0-9]+)?)\s*（")

by_name = {x["name"]: x for x in MAN}
ok, bad = 0, []
for name, fn, args, (lo, hi), label in CASES:
    x = by_name[name]
    txt = io.open(x["path"], encoding="utf-8", errors="replace").read()
    m = ACC.search(txt)
    if not m:
        bad.append((name, "header 无验收向量", "", ""))
        continue
    got = float(m.group(1))
    exp = float(fn(*args))
    rel = abs(got - exp) / max(abs(exp), 1e-12)
    aok = (rel <= 1e-6) or (abs(got - exp) <= 5e-7)
    rng = (lo <= exp <= hi)
    flag = "OK" if (aok and rng) else ("RANGE" if aok else "MISMATCH")
    if flag == "OK":
        ok += 1
    else:
        bad.append((name, flag, got, exp))
    print("%-44s 头值=%-14s 复核=%-14.6g rel=%.2e %s" % (name, m.group(1), exp, rel, flag if flag != "OK" else ""))

print("数值回代 %d/%d 一致（含量级合理性断言）" % (ok, len(CASES)))
for b in bad:
    print("  !!", b)
