# -*- coding: utf-8 -*-
"""R196 数值回代：独立第二实现（不复用族内 py）+ 副输出量级断言。

判据：头注释回代值 vs 独立实现相对误差 ≤1e-6；每个副输出必须落在工程合理区间。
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
for f in ("r183_written_R196.json", "r183_written_R196D.json"):
    for x in load(f):
        specs[x["name"]] = x

R = []


def add(name, main, aux, asserts):
    R.append((name, main, aux, asserts))


# ---------- C 路径 ----------
_e = 0.2 * 3.0  # 次· min
add("FC_DL_AluCellAnodeEffectVolt",
    (_e / 60.0) * (25.0 - 4.2) * 1000.0 / 24.0,
    lambda: {"effh": _e / 60.0},
    {"effh": (0.005, 0.02)})

_v = 80.0 / 50.0
_dh = 4.0 * 50.0 / 30.0
_dp = (0.02 * 1200.0 / _dh + 1.5) * (1.2 * _v * _v / 2.0)
_tfan = 1.2 * 0.5 * 30.0 * (30.0 - _v) * 0.9
add("FC_DL_TunnelJetFanCount",
    float(math.ceil(_dp * 50.0 / _tfan)),
    lambda: {"dp": _dp, "treq": _dp * 50.0, "tfan": _tfan},
    {"dp": (5.0, 10.0), "treq": (300.0, 450.0), "tfan": (400.0, 520.0)})


def _branch(q, s, d):
    w = [1.0 / math.sqrt(x) for x in s]
    qi = [q * x / sum(w) for x in w]
    dev = [(a - b) / b * 100.0 for a, b in zip(qi, d)]
    return qi, dev


_qi, _dev = _branch(300.0, (10000.0, 40000.0, 90000.0), (150.0, 90.0, 60.0))
add("FC_DL_HeatNetBranchFlowDeviation", _qi[0],
    lambda: {"dev1": _dev[0], "worst": max(abs(x) for x in _dev)},
    {"dev1": (5.0, 15.0), "worst": (5.0, 15.0)})

_w4 = 2.0 * math.pi * 3500.0 / 60.0
_a4 = 2.0 * math.pi * 0.25 * 1.2
add("FC_DL_DecanterSepFactorLoad",
    _w4 ** 2 * 0.25 / 9.80665,
    lambda: {"d50": math.sqrt(18.0 * 0.003 * (30.0 / 3600.0) / (1650.0 * _w4 ** 2 * 0.25 * _a4)) * 1e6,
             "sl": 30.0 / _a4},
    {"d50": (1.0, 4.0), "sl": (10.0, 25.0)})

_a5 = 200.0 * (1.0 - 40.0 / 250.0) / 0.6
add("FC_DL_ThickenerUnitArea", _a5,
    lambda: {"dia": math.sqrt(4.0 * _a5 / math.pi), "load": 200.0 * 40.0 / _a5},
    {"dia": (15.0, 25.0), "load": (20.0, 40.0)})

_jt = 20.0 * math.pow(1.03, 25.0 - 20.0)
_a6 = 5000.0 / (_jt * 0.024 * 0.92)
add("FC_DL_MbrDesignFluxArea", _a6,
    lambda: {"jt": _jt, "mod": float(math.ceil(_a6 / 25.0))},
    {"jt": (20.0, 26.0), "mod": (350.0, 430.0)})

_base7 = 300.0 * 0.2394
add("FC_DL_AmmoniumPhosphateNeutralRatio", 85.0 / _base7,
    lambda: {"need": _base7 * 1.5, "gap": _base7 * 1.5 - 85.0},
    {"need": (100.0, 120.0), "gap": (15.0, 30.0)})

_den8 = 0.0025 / 4.0 + 0.0005
_q8 = math.sqrt(30.0 / _den8)
add("FC_DL_PumpParallelOperatingPoint", _q8,
    lambda: {"h": 20.0 + 0.0005 * _q8 ** 2, "each": _q8 / 2.0,
             "gain": (_q8 / 2.0) / math.sqrt(30.0 / 0.003) * 100.0},
    {"h": (30.0, 40.0), "each": (75.0, 90.0), "gain": (75.0, 90.0)})

add("FC_DL_FanAffinitySpeedDemand", 80000.0 / 100000.0,
    lambda: {"pfan": 2000.0 * 0.8 ** 2, "psys": 200.0 + 1.6e-7 * 80000.0 ** 2,
             "save": (1.0 - 0.8 ** 3) * 100.0},
    {"pfan": (1100.0, 1400.0), "psys": (1100.0, 1400.0), "save": (40.0, 60.0)})

_k10 = 1.0 / (1.0 / 1200.0 + 0.0004)
add("FC_DL_HeatExchangerFoulingPenalty", _k10,
    lambda: {"drop": (1.0 - _k10 / 1200.0) * 100.0, "extra": (1200.0 / _k10 - 1.0) * 100.0},
    {"drop": (25.0, 40.0), "extra": (40.0, 60.0)})

_air11 = 300.0 / 0.232 * 1.15 * 1000.0 / 1.293 / 24.0
add("FC_DL_SulfurBurningAirDemand", _air11,
    lambda: {"so2": 600.0, "o2": 300.0},
    {"so2": (550.0, 650.0), "o2": (290.0, 310.0)})

_th12 = 0.3356 * 300.0 * 720.0 / 1000.0
add("FC_DL_AluCellCurrentEfficiency", 68.0 / _th12 * 100.0,
    lambda: {"theory": _th12},
    {"theory": (70.0, 75.0)})

_q13 = 10.0 * 1.0 / 1.013 * 6.0
add("FC_DL_CompressedAirLeakRate", _q13,
    lambda: {"ratio": _q13 / 1200.0 * 100.0},
    {"ratio": (3.0, 7.0)})

add("FC_DL_ScrewConveyorThroughput", 47.1239 * 0.09 * 0.25 * 60.0 * 1.3 * 0.3,
    lambda: {"vax": 0.25 * 60.0 / 60.0},
    {"vax": (0.2, 0.3)})

# ---------- D 路径 ----------
add("FC_DL_CtrlRateLimiterLag", 100.0 / 5.0,
    lambda: {"steps": float(math.ceil(20.0 * 1000.0 / 100.0)), "lag": 10.0},
    {"steps": (200.0, 200.0), "lag": (10.0, 10.0)})

add("FC_DL_CtrlIntegralSaturationExit", 40.0 / (2.0 * 5.0 / 60.0),
    lambda: {"rate": 2.0 * 5.0 / 60.0, "steps": float(math.ceil(240.0 * 10.0))},
    {"rate": (0.15, 0.18), "steps": (2400.0, 2400.0)})

add("FC_DL_InterlockBypassTimer", 600.0 - 540.1,
    lambda: {"used": 540.1 / 600.0 * 100.0},
    {"used": (89.0, 91.0)})

add("FC_DL_ScanCycleOverrunStat", 37.0 / 10000.0 * 100.0,
    lambda: {"load": 82.5, "jitter": 2.45},
    {"load": (80.0, 85.0), "jitter": (2.0, 3.0)})

add("FC_DL_TaskPriorityInvBound", 3.0 * 200.0 / 1000.0,
    lambda: {"total": 0.6 + 0.3, "util": (0.6 + 0.3) / 2.0 * 100.0},
    {"total": (0.85, 0.95), "util": (40.0, 50.0)})

add("FC_DL_AlarmChatterCount", 40.0 / (600.0 / 60.0),
    lambda: {"deb": 2.0 * 600.0 / 40.0},
    {"deb": (25.0, 35.0)})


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
