# -*- coding: utf-8 -*-
"""R197 数值回代：独立第二实现（不复用族内 py）+ 副输出量级断言。

判据：头注释回代值 vs 独立实现相对误差 ≤1e-6；每个副输出必须落在工程合理区间。
第二实现一律换算式分组写（不复用族内 PY 的括号结构），避免同源错误。
"""
import io
import json
import math
import os

LIB = r"C:\Library"
D = os.path.join(LIB, "_Staging_Raw", "2026-12-13")


def load(f):
    return json.load(io.open(os.path.join(D, f), encoding="utf-8"))


specs = {}
for f in ("r183_written_R197C.json", "r183_written_R197D.json"):
    for x in load(f):
        specs[x["name"]] = x

R = []


def add(name, main, aux, asserts):
    R.append((name, main, aux, asserts))


# ---------- C 路径 ----------
_q = 3200.0 * 35.0 * 1000.0 + 1500.0 * 3600.0      # 总热入力 kJ/h
add("FC_DL_GlassMelterPullEnergy", 450.0 / 250.0,
    lambda: {"heat": _q / (450.0 / 24.0 * 1000.0), "kwsh": 1500.0 * 3600.0 / _q * 100.0},
    {"heat": (5500.0, 7000.0), "kwsh": (3.0, 6.0)})

_o2 = 25000.0 * 0.62 * 1.4277 * 24.0 / 1000.0      # 供氧 t/d
add("FC_DL_FlashFurnaceOxygenRatio", _o2 / 1200.0,
    lambda: {"need": 1200.0 * (0.26 * 0.3777 + 0.30 * 1.0),
             "dev": (_o2 / 1200.0 - 0.44) / 0.44 * 100.0},
    {"need": (400.0, 560.0), "dev": (-5.0, 5.0)})

_th = 8000.0 * 0.955 * 0.80 + 2000.0 * 0.88 * 0.75   # 理论浸出物 kg
_ex = 560.0 * 100.0 * (1.0 + 0.0039 * 12.5) * 0.125  # 麦汁浸出物 kg
add("FC_DL_BrewhouseExtractYield", _ex / _th * 100.0,
    lambda: {"loss": 100.0 - _ex / _th * 100.0},
    {"loss": (0.5, 3.0)})

_t = 1200.0 / 2000.0 * 60.0                          # 接触时间 min
_k = 0.06 * _t
_dec = (1.0 - math.exp(-_k)) / _k
add("FC_DL_ChlorineCtDisinfection", 0.8 * _dec * _t,
    lambda: {"t": _t, "req": 6.0 * (1.0 + 0.05 * (20.0 - 12.0))},
    {"t": (30.0, 40.0), "req": (8.0, 9.0)})

_p = 600.0 * 1000.0 * 7500.0 / 86400.0               # 入炉热功率 kW
add("FC_DL_IncineratorGrateHeatLoad", _p / 110.0,
    lambda: {"steam": _p * 0.82 / 2400.0 * 3.6, "util": _p / 110.0 / 500.0 * 100.0},
    {"steam": (55.0, 70.0), "util": (85.0, 100.0)})

_tn = math.tan(37.0 * math.pi / 180.0)
_hm = 30.0 * _tn
_sec = (60.0 + (60.0 - 2.0 * 14.0 / _tn)) / 2.0 * 14.0
add("FC_DL_StockyardPileCapacity", _sec * 200.0 * 0.75,
    lambda: {"ton": _sec * 200.0 * 0.75 * 0.85, "days": _sec * 200.0 * 0.75 * 0.85 / 8000.0},
    {"ton": (65000.0, 82000.0), "days": (8.0, 11.0)})

_ar = 80.0 * 1000.0 / 8.314 * (1.0 / 416.15 - 1.0 / 423.15)
_kk = math.exp(_ar)
add("FC_DL_RubberCurePlateauTime", 12.0 / _kk * (6.0 / 6.0) ** 0.6,
    lambda: {"k": _kk, "pl": 12.0 / _kk * 1.15},
    {"k": (1.2, 1.8), "pl": (8.5, 10.5)})

add("FC_DL_InjectionClampTonnage", 35.0 * 120.0 * 4.0 * 0.1 * 1.2,
    lambda: {"util": 35.0 * 120.0 * 4.0 * 0.1 * 1.2 / 2500.0 * 100.0},
    {"util": (70.0, 90.0)})

_fb = 900.0 / 24.0 * 1000.0
_ev = _fb * (1.0 / 0.45 - 1.0 / 0.92)
add("FC_DL_PaperMachineSteamDemand", _ev,
    lambda: {"steam": _ev * 1.35 / 1000.0, "spec": _ev * 1.35 / 1000.0 / (900.0 / 24.0)},
    {"steam": (50.0, 65.0), "spec": (1.3, 1.8)})

_qk = 250.0 * 3100.0 * 1000.0 / 3600.0              # kJ/s
add("FC_DL_CementKilnCoalFeed", _qk * 3.6 * 0.85 / 25000.0,
    lambda: {"alt": _qk * 3.6 * 0.15 / 15000.0},
    {"alt": (6.0, 9.0)})

_r = 4.0
_hc = _r * math.tan(35.0 * math.pi / 180.0)
_ab = math.pi * _r * _r
add("FC_DL_SiloLevelStratify", _ab * _hc / 3.0 + _ab * (12.0 - _hc),
    lambda: {"ton": (_ab * _hc / 3.0 + _ab * (12.0 - _hc)) * 0.65, "fill": 12.0 / 20.0 * 100.0},
    {"ton": (280.0, 380.0), "fill": (55.0, 65.0)})

add("FC_DL_VacuumSaltSteamRate", 250.0 / 70.0,
    lambda: {"spec": 65.0 / 70.0, "evap": 250.0 * 1.2 * 0.74},
    {"spec": (0.7, 1.2), "evap": (180.0, 260.0)})

_ev2 = 5000.0 - 5000.0 * 0.82 / 0.875
add("FC_DL_TobaccoDryerMoisture", _ev2,
    lambda: {"kw": _ev2 * 2257.0 / 3600.0,
             "eff": (_ev2 * 2257.0 / 3600.0) / (900.0 * 2700.0 / 3600.0) * 100.0},
    {"kw": (150.0, 250.0), "eff": (20.0, 40.0)})

add("FC_DL_DyeExhaustionRate", (2.0 - 0.24) / 2.0 * 100.0,
    lambda: {"owf": 2000.0 * 1.76 / (100.0 * 1000.0) * 100.0, "ratio": 2000.0 / 100.0},
    {"owf": (3.0, 4.0), "ratio": (15.0, 25.0)})

# ---------- D 路径 ----------
add("FC_DL_CtrlGainScheduleBlend", 1.8 + (0.9 - 1.8) * (62.0 - 40.0) / (80.0 - 40.0),
    lambda: {"w": (62.0 - 40.0) / (80.0 - 40.0)},
    {"w": (0.4, 0.7)})

_al = 0.2 / (0.2 + 0.1)
_gn = 2.0 / 0.1 * (1.0 - _al) * math.sqrt(2.0)
add("FC_DL_CtrlDerivativeNoiseGain", _gn * 0.05 * 2.0,
    lambda: {"al": _al, "gn": _gn},
    {"al": (0.6, 0.7), "gn": (8.0, 11.0)})

add("FC_DL_MsgQueueBacklogDrain", 1500.0 / (900.0 - 820.0),
    lambda: {"util": 820.0 / 900.0 * 100.0},
    {"util": (85.0, 95.0)})

_fold = 1430.0 - 1000.0
add("FC_DL_SampleAliasFreqFold", _fold if _fold <= 500.0 else 1000.0 - _fold,
    lambda: {"nh": 1000.0 / 2.0, "snr": 6.02 * 16.0 + 1.76},
    {"nh": (495.0, 505.0), "snr": (95.0, 100.0)})

add("FC_DL_SensorStuckDetect", 39 + (1 if abs(52.31 - 52.31) < 0.01 else 0),
    lambda: {"pct": 40.0 / 40.0 * 100.0, "delta": 0.0},
    {"pct": (95.0, 105.0), "delta": (-0.001, 0.001)})

_alw = 800.0 * (1.0 - 0.20)
add("FC_DL_SafetyChainResponseTime", 180.0 + 60.0 + 350.0,
    lambda: {"allow": _alw, "util": 590.0 / _alw * 100.0},
    {"allow": (630.0, 650.0), "util": (85.0, 100.0)})


def main():
    bad = 0
    auxbad = 0
    for name, main_val, aux_fn, asserts in R:
        sp = specs.get(name)
        if not sp:
            print("!! %s 未在 written.json" % name)
            bad += 1
            continue
        head = io.open(sp["path"], encoding="utf-8").read()
        m = head.split("→")[1].split("（")[0].strip() if "→" in head else ""
        try:
            got = float(m)
        except Exception:
            got = None
        if got is None:
            print("!! %-42s 头注释无回代值" % name)
            bad += 1
        else:
            rel = abs(got - main_val) / max(1e-12, abs(main_val))
            if rel > 1e-6:
                print("!! %-42s 回代 %s vs 独立 %s rel=%.3e" % (name, got, main_val, rel))
                bad += 1
        aux = aux_fn()
        for k, v in aux.items():
            if k not in asserts:
                continue
            lo, hi = asserts[k]
            if not (lo - 1e-9 <= float(v) <= hi + 1e-9):
                print("!! %-42s 副输出 %s=%s 越界 [%s, %s]" % (name, k, v, lo, hi))
                auxbad += 1
        print("%-42s main=%-13.6g aux=%s" % (name, main_val,
              ",".join("%s=%.6g" % (k, float(v)) for k, v in aux.items()) or "-"))
    print("\n数值回代 %d/%d 一致 ｜ 副输出断言 %d 处越界" % (len(R) - bad, len(R), auxbad))
    return 0 if (bad == 0 and auxbad == 0) else 1


if __name__ == "__main__":
    raise SystemExit(main())
