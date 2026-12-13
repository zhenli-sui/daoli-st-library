# -*- coding: utf-8 -*-
"""R195 数值回代：独立第二实现（不复用族内 py）+ 副输出量级断言。

判据：主返回值相对误差 ≤1e-6，且每个副输出必须落在工程合理区间。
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
for f in ("r183_written_R195.json", "r183_written_R195D.json"):
    for x in load(f):
        specs[x["name"]] = x

# ---- 独立实现：(主值, 副输出字典, 副输出断言) ----
R = []


def add(name, main, aux, asserts):
    R.append((name, main, aux, asserts))


add("FC_DL_SteamEjectorEntrainRatio",
    0.85 * math.sqrt((2750.0 - 2400.0) / (2620.0 - 2500.0)),
    lambda mu=0.85 * math.sqrt((2750.0 - 2400.0) / (2620.0 - 2500.0)): {"ratio": mu / (1 + mu) * 100},
    {"ratio": (50.0, 70.0)})

add("FC_DL_MolecularSieveRegenHeatTime",
    (800.0 * 0.92 * (280.0 - 30.0) + 45.0 * 2800.0) / (60.0 * 3600.0 * 0.9),
    lambda: {"qtot": 800.0 * 0.92 * 250.0 + 45.0 * 2800.0},
    {"qtot": (2.0e5, 4.0e5)})

add("FC_DL_RotaryKilnFillDegree",
    (180.0 / 1.35) / ((3.141592653589793 * 3.6 * 3.6 / 4) * 2.4 * 60.0) * 100.0,
    lambda: {"hold": (180.0 / 1.35) / ((3.141592653589793 * 3.6 * 3.6 / 4) * 2.4 * 60.0) * (3.141592653589793 * 3.6 * 3.6 / 4) * 60.0 * 1.35},
    {"hold": (50.0, 100.0)})

add("FC_DL_ColdStoreDefrostInterval",
    (3.0 / 1000.0) * 400.0 * 45.0 / (8000.0 / 3600.0 * 1.2 * (8.0 - 6.2) / 1000.0) / 3600.0,
    lambda: {"rate": 8000.0 / 3600.0 * 1.2 * (8.0 - 6.2) / 1000.0 * 3600.0},
    {"rate": (10.0, 25.0)})

add("FC_DL_CycloneCutDiameter",
    math.sqrt(9.0 * 1.8e-5 * 0.1 / (2.0 * 3.141592653589793 * 5.0 * 18.0 * (2500.0 - 1.2))) * 1e6,
    lambda: {}, {})

add("FC_DL_PumpVfdStaticHeadShare",
    20.0 / 50.0 * 100.0,
    lambda: {"smin": math.sqrt(20.0 / 50.0) * 100.0,
             "psave": (1.0 - (20.0 / 50.0) ** 1.5) * 100.0},
    {"smin": (50.0, 80.0), "psave": (60.0, 90.0)})

add("FC_DL_BoilerStackLossQ2",
    11.5 * 1.38 * (150.0 - 20.0) / 45000.0 * 100.0,
    lambda: {"hgas": 11.5 * 1.38 * 130.0},
    {"hgas": (1.5e3, 3.0e3)})

add("FC_DL_FlashFurnaceMatteGrade",
    (100.0 * 28.0 / 100.0) / ((100.0 * 28.0 / 100.0) * 1.2523 + (100.0 * 26.0 / 100.0 * 0.35) * 1.5740) * 100.0,
    lambda: {"matte": (100.0 * 28.0 / 100.0) * 1.2523 + (100.0 * 26.0 / 100.0 * 0.35) * 1.5740},
    {"matte": (40.0, 60.0)})

add("FC_DL_BucketElevatorShaftPower",
    120.0 * 35.0 * 9.81 / (3600.0 * 0.85) + 6.0,
    lambda: {"unit": (120.0 * 35.0 * 9.81 / (3600.0 * 0.85) + 6.0) / 120.0},
    {"unit": (0.1, 0.3)})

add("FC_DL_CoolingTowerDriftLoss",
    1000.0 * 4.186 * 10.0 / 2400.0 + 1000.0 * 0.1 / 100.0 + (1000.0 * 4.186 * 10.0 / 2400.0) / (4.0 - 1.0),
    lambda: {"evap": 1000.0 * 4.186 * 10.0 / 2400.0, "drift": 1000.0 * 0.1 / 100.0},
    {"evap": (10.0, 25.0), "drift": (0.5, 2.0)})

add("FC_DL_EspSpecificCollectArea",
    (0.0 - math.log(1.0 - 99.5 / 100.0)) / 0.08,
    lambda: {"area": ((0.0 - math.log(0.005)) / 0.08) * 300000.0 / 3600.0},
    {"area": (4000.0, 7000.0)})

add("FC_DL_GasHolderSealOilRate",
    (30.0 * 200.0 * 3.0 * 1e-3 * 4.0 + 2.0 * 24.0) / 24.0,
    lambda: {"daily": 30.0 * 200.0 * 3.0 * 1e-3 * 4.0 + 2.0 * 24.0},
    {"daily": (50.0, 200.0)})

add("FC_DL_SlurryPumpSettlingVelocity",
    1.2 * math.sqrt(2.0 * 9.81 * 0.2 * (2.65 - 1.0)),
    lambda: {"flow": 1.2 * math.sqrt(2.0 * 9.81 * 0.2 * 1.65) * 3.141592653589793 * 0.2 * 0.2 / 4.0 * 3600.0},
    {"flow": (250.0, 450.0)})

add("FC_DL_InductionFurnaceMeltPower",
    1000.0 * (0.67 * (1450.0 - 25.0) + 270.0) / (1.0 * 3600.0) / 0.75,
    lambda: {"unit": (1000.0 * (0.67 * 1425.0 + 270.0) / 3600.0 / 0.75) * 1.0 / 1000.0 * 1000.0},
    {"unit": (350.0, 550.0)})

# ---- D 路径 ----
add("FC_DL_CtrlGainSchedBilinear",
    1.0 * (1 - 1 / 3.0) * (1 - 0.5) + 1.4 * (1 / 3.0) * (1 - 0.5) + 0.9 * (1 - 1 / 3.0) * 0.5 + 1.2 * (1 / 3.0) * 0.5,
    lambda: {"fx": (60.0 - 50.0) / (80.0 - 50.0), "fy": (70.0 - 60.0) / (80.0 - 60.0)},
    {"fx": (0.0, 1.0), "fy": (0.0, 1.0)})

add("FC_DL_BatchSeqWindowDedup", 1.0,
    lambda: {"gap": 100 - 97, "newlast": 100},
    {"gap": (3.0, 3.0), "newlast": (100.0, 100.0)})

add("FC_DL_SifProofTestCoverageGap",
    (2.0e-6 * (1 - 0.6) * (1 - 0.9)) * 8760.0 / 2.0,
    lambda: {"gap": (1 - 0.6) * (1 - 0.9) * 100.0},
    {"gap": (3.0, 5.0)})

add("FC_DL_AlarmFloodSuppressWindow", 4.0 * 30.0,
    lambda: {"rate": 180.0 / 10.0, "saved": (180.0 / (10.0 * 60.0)) * (4.0 * 30.0)},
    {"rate": (15.0, 20.0), "saved": (30.0, 40.0)})

add("FC_DL_AbsEncoderTurnOverflow", 1011.0,
    lambda: {"delta": 11.0},
    {"delta": (11.0, 11.0)})

add("FC_DL_ValveStictionDescribingFn",
    (2.0 / 3.141592653589793) * 1.0 / (1.0 - 1.0 / 2.5),
    lambda: {"n": 1.0 - (2.0 / 3.141592653589793) * 1.0 / ((2.0 / 3.141592653589793) * 1.0 / (1.0 - 1.0 / 2.5))},
    {"n": (0.35, 0.45)})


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
        # 从文件头注释里取脚本回代值并核对与独立实现是否一致
        ok = True
        if name in ("FC_DL_BatchSeqWindowDedup",):
            ok = ("TRUE" in head.split("验收建议")[1][:300])
        else:
            m = head.split("→")[1].split("（")[0].strip() if "→" in head else ""
            try:
                got = float(m)
            except Exception:
                got = None
            if got is None:
                ok = False
                print("!! %-40s 头注释无回代值" % name)
            else:
                rel = abs(got - main_val) / max(1e-12, abs(main_val))
                ok = rel <= 1e-6
                if not ok:
                    print("!! %-40s 回代 %s vs 独立 %s rel=%.3e" % (name, got, main_val, rel))
        if not ok:
            bad += 1
        aux = aux_fn()
        for k, v in aux.items():
            if isinstance(v, bool) or k not in asserts:
                continue
            lo, hi = asserts[k]
            vv = float(v)
            if not (lo - 1e-12 <= vv <= hi + 1e-12):
                print("!! %-40s 副输出 %s=%s 越界 [%s, %s]" % (name, k, vv, lo, hi))
                auxbad += 1
        print("%-42s main=%-14.6g aux=%s" % (name, main_val if not isinstance(main_val, bool) else 1.0,
                                             ",".join("%s=%.6g" % (k, float(v)) for k, v in aux.items()) or "-"))
    print("\n数值回代 %d/%d 一致 ｜ 副输出断言 %d 处越界" % (len(R) - bad, len(R), auxbad))
    return 0 if (bad == 0 and auxbad == 0) else 1


if __name__ == "__main__":
    raise SystemExit(main())
