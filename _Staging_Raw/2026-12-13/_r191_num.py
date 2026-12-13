# -*- coding: utf-8 -*-
"""R191 数值回代独立复核：用与族定义不同写法的第二实现重算 20 件返回值，
与件头「验收建议」里由 emit 写下的值逐件比对（相对误差 >1e-6 即判不一致）。

注意：第二实现同样可能写错（R190 教训：π/60 写成 2π/60）。故另附量级合理性断言，
任何一件量级不合理都先怀疑公式而非放行。
"""
import io
import json
import math
import os
import re

LIB = r"C:\Library"
TODAY = "2026-12-13"

# 第二实现：参数顺序与表达式写法刻意与族内 py 不同
def v01(f, S, N, c, rho, ho, pmin, p):
    return (f / 1.0) * ((S * 700.0 + N * 1600.0 + c * 250.0) / 100.0) * 1.05

def v02(q, d, dh, A, U, dT, m):
    need = q * d * dh / 3600.0
    avail = A * U * dT / 1.0e3
    return 100.0 * (avail / need - 1.0)

def v03(G, tfw, tsat, cp, r, tol):
    return G * cp * (tsat - tfw) / r

def v04(C, Sd, Gd, W, ms, mg, wmin):
    return W - Sd * (ms / 100.0) - Gd * (mg / 100.0)

def v05(pb, agg, T, M):
    return 100.0 * pb / (100.0 - pb)

def v06(P, w1, w2, Q):
    return (P * 1000.0 / 3600.0) * ((w1 - w2) / (100.0 - w2)) * Q

def v07(g0, x, loss):
    return g0 * x * (100.0 - loss) / 10000.0

def v08(V, abv, feed, rho):
    return 100.0 * (V * abv / 65.0) * rho / feed

def v09(oil, strip, vac, vmax):
    return oil * 1000.0 * strip / 100.0

def v10(V, cin, we, csat):
    return (V * cin - (V - we) * csat) / 1000.0

def v11(F, C, T):
    return 100.0 * C / F * (F - T) / (C - T)

def v12(n, V, P):
    return 100.0 * P / (n * V * 60.08 / (62.0 * 1000.0))

def v13(li, fe, p, tgt, tol):
    return ((li / fe) / tgt - 1.0) * 100.0

def v14(L, T, K, N, km):
    return 100.0 * N * (T + K) / (L * 1000.0)

def v15(w, L, emax):
    return math.degrees(w * L) - 2.0 * math.degrees(math.atan(0.5 * w * L))

def v16(i, span, shift):
    dp = (i - 4.0) * span / 16.0 + shift
    return 100.0 * math.sqrt(dp / span)

def v17(ldu, ti, tb, tp, pmax):
    return ldu * ti / 2.0 * (1.0 - tb / tp) + tb / tp

def v18(v0, q, p1, p2, n):
    return (v0 / q) * ((p1 / p2) ** (1.0 / n) - 1.0)

def v19(m, cp, dT, t, cw, dTw):
    q = m * cp * dT / t
    return (q / (cw * dTw)) * 3.6

def v20(sinad, fs, emin):
    return (sinad - 1.76) / 6.02

CASES = [
    ("FC_DL_HydrocrackerChemH2DemandCalc", v01, (100.0, 2.0, 0.15, 60.0, 0.85, 800.0, 8.0, 12.5), (1e3, 1e5), "Nm3/h 总氢耗"),
    ("FC_DL_LngAmbientVaporizerMarginCalc", v02, (5000.0, 0.72, 830.0, 560.0, 30.0, 60.0, 10.0), (0.0, 100.0), "换热裕度 %"),
    ("FC_DL_DeaeratorSteamDemandCalc", v03, (200.0, 40.0, 104.0, 4.1868, 2250.0, 1.0), (5.0, 60.0), "蒸汽 t/h"),
    ("FC_DL_ConcreteBatchMoistureCorrectCalc", v04, (320.0, 720.0, 1080.0, 175.0, 4.0, 0.5, 140.0), (100.0, 200.0), "加水 kg/m3"),
    ("FC_DL_AsphaltMixOilStoneRatioCalc", v05, (5.0, 240.0, 45.0, 3000.0), (3.0, 9.0), "油石比 %"),
    ("FC_DL_GypsumBoardDryerHeatDutyCalc", v06, (30.0, 25.0, 1.0, 4200.0), (1e3, 2e4), "热负荷 kW"),
    ("FC_DL_HfcsIsomerizationFructoseYieldCalc", v07, (200.0, 42.0, 3.0), (50.0, 120.0), "果糖 t/d"),
    ("FC_DL_BaijiuDistillLiquorYieldCalc", v08, (1200.0, 62.0, 2500.0, 0.9), (30.0, 55.0), "出酒率 %"),
    ("FC_DL_VegoilDeodorizerStripSteamCalc", v09, (20.0, 1.2, 0.3, 0.5), (100.0, 500.0), "汽耗 kg/h"),
    ("FC_DL_SolarSaltEvapCrystalYieldCalc", v10, (500.0, 280.0, 120.0, 317.0), (5.0, 40.0), "析盐 t/d"),
    ("FC_DL_KclFlotationRecoveryCalc", v11, (18.0, 92.0, 2.0), (80.0, 98.0), "回收率 %"),
    ("FC_DL_WhiteCarbonSilicaYieldCalc", v12, (100.0, 60.0, 3.2), (40.0, 70.0), "收率 %"),
    ("FC_DL_LfpPrecursorMolarRatioCalc", v13, (1.05, 1.0, 1.0, 1.03, 2.0), (-5.0, 5.0), "偏差 %"),
    ("FC_DL_WaferDiamondSawYieldCalc", v14, (800.0, 180.0, 120.0, 2500.0, 800.0), (88.0, 98.0), "出片率 %"),
    ("FC_DL_PadeDelayPhaseErrorCalc", v15, (1.0, 0.5, 5.0), (0.0, 5.0), "相位误差 °"),
    ("FC_DL_DpTransmitterSqrtShiftCalc", v16, (12.0, 100.0, -20.0), (40.0, 70.0), "流量 %"),
    ("FC_DL_DiagSifBypassPfdImpactCalc", v17, (1e-6, 8760.0, 24.0, 8760.0, 0.01), (1e-3, 1e-2), "PFDavg"),
    ("FC_DL_AccumulatorHoldTimeCalc", v18, (10.0, 0.02, 16.0, 14.0, 1.4), (20.0, 90.0), "保压 min"),
    ("FC_DL_JacketCoolingWaterFlowCalc", v19, (2000.0, 3.5, 40.0, 3600.0, 4.18, 8.0), (2.0, 20.0), "冷却水 m3/h"),
    ("FC_DL_AdcEnobFromSinadCalc", v20, (72.0, 10.0, 10.0), (8.0, 16.0), "ENOB bit"),
]

MAN = json.load(io.open(os.path.join(LIB, "_Staging_Raw", TODAY, "r183_written_R191C.json"), encoding="utf-8"))
MAN += json.load(io.open(os.path.join(LIB, "_Staging_Raw", TODAY, "r183_written_R191D.json"), encoding="utf-8"))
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
    # 件头值按 6 位小数截断显示，故容差 = 相对 1e-6 或 绝对 5e-7（取宽者）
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
if bad:
    for b in bad:
        print("  !!", b)
