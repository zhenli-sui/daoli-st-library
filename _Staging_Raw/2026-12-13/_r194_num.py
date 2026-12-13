# -*- coding: utf-8 -*-
"""R194 数值回代：第二实现（写法/代数形式刻意与族内 py 不同）+ 副输出量级断言。
主返回值与件头「验收建议」数字比对；副输出另设工程区间，专抓「主返回对、副输出错」。"""
import io
import json
import math
import os
import re
import sys

LIB = r"C:\Library"
TODAY = "2026-12-13"
BASE = os.path.join(LIB, "_Staging_Raw", TODAY)
sys.path.insert(0, BASE)
sys.path.insert(0, r"C:\Library\_tools")
import _r194_c as C  # noqa: E402
import _r194_d as D  # noqa: E402

VALS = {}
for it in list(C.ITEMS) + list(D.ITEMS):
    VALS[it[1]] = it[6]

RE_ACC = re.compile(r"代入 .*? → ([-\d.eE+]+)（脚本回代")


def second(n, v):
    """第二实现：与族内 py 代数形式不同（换元/换序/级数），仅取主返回值与副输出。"""
    if n == "FC_DL_AmmoniaChillerSeparationTemp":
        ps = math.exp(15.4941 - 2058.19 / (v["rTc"] + 239.5))
        yeq = ps / (v["rP"] * 1e3)
        y0 = v["rY0"]
        return 100.0 * (y0 - yeq) / y0 if yeq < y0 else 0.0, {"rNet": (y0 - max(yeq, 0)) * 100.0}

    if n == "FC_DL_CrackerCoilResidenceTime":
        n_dot = v["rM"] / 3.6 / v["rMw"]          # kg/h→g/s 除 g/mol 得 mol/s
        vol = v["rV"] / 1000.0
        t = vol / (n_dot * 8.314 * v["rT"] / (v["rP"] * 1e6))
        return t * 1e3, {}

    if n == "FC_DL_VcmInitiatorHalfLifeTemp":
        e = v["rEa"] * 1000.0 / 8.314
        return v["rTh"] * math.exp(e / v["rT"] - e / v["rTref"]), {}

    if n == "FC_DL_FreezeDrySublimationRate":
        q = v["rK"] * v["rA"] * (v["rTsh"] - v["rTp"])
        return q * 3.6 / v["rDh"], {}            # W/(kJ/kg)=g/s → kg/h 用 3.6

    if n == "FC_DL_DetergentRinseResidueCount":
        c, n_ = v["rC0"], 0                     # 逐次稀释仿真（与对数式独立）
        while c > v["rClim"] and n_ < 500:
            c *= v["rVr"] / (v["rVr"] + v["rVb"])
            n_ += 1
        return n_, {}

    if n == "FC_DL_EnzymeMichaelisRate":
        s, km, ki = v["rS"], v["rKm"], v["rKi"]
        return v["rVmax"] / (1.0 + km / s + s / ki), {}   # 分子分母同除 S

    if n == "FC_DL_RailBrakeDistanceReaction":
        vf = v["rV"] / 3.6
        a = v["rMu"] * 9.81 / (1.0 + v["rGam"])
        return vf * v["rTr"] + vf ** 2 / (2.0 * a), {}

    if n == "FC_DL_BiomassMoistureLhvCorrection":
        m = v["rM"] / 100.0
        return max(0.0, v["rLhvDry"] - m * (v["rLhvDry"] + 2.443)), {}   # 展开式

    if n == "FC_DL_LandfillGasGensetFuelRate":
        return 36000.0 / (v["rEta"] * v["rY"] * v["rLhv"]), {}

    if n == "FC_DL_UhvShuntReactorRating":
        w = 2.0 * math.pi * v["rF"]
        qc = v["rU"] ** 2 * w * v["rC"] * 1e-6 * v["rLen"]
        return qc * v["rDeg"] / 100.0, {"rQc": qc}

    if n == "FC_DL_GasTurbineInletAirCooling":
        return v["rP"] * (math.sqrt(v["rTref"]) / math.sqrt(v["rTair"]) - 1.0), {}

    if n == "FC_DL_EdmDischargeEnergyRoughness":
        e = 0.5 * (v["rC"] * 1e-6) * v["rU"] ** 2
        ipk = v["rU"] * math.sqrt((v["rC"] * 1e-6) / (v["rL"] * 1e-6))
        return v["rK"] * e ** 0.25, {"rE": e * 1000.0, "rIpk": ipk}

    if n == "FC_DL_CompositeCureExothermPeak":
        return v["rT"] + v["rH"] * v["rDa"] / v["rCp"], {"rDtd": v["rH"] * v["rDa"] / v["rCp"]}

    if n == "FC_DL_CageAquacultureDoBalance":
        w = v["rBio"] * (v["rFeed"] / 100.0) * v["rOx"] / 24.0
        return w * 1e3 / (v["rDin"] - v["rDout"]), {"rW": w}

    if n == "FC_DL_ImcLambdaPidGain":
        return v["rTau"] / (v["rK"] * (v["rLam"] + v["rTheta"])), \
               {"rTi": v["rTau"], "rTf": v["rTheta"] / 2.0}

    if n == "FC_DL_ExternalResetBackCalcGain":
        return math.sqrt(1.0 / v["rTi"]) * math.sqrt(1.0 / v["rTd"]), \
               {"rTt": math.sqrt(v["rTi"] * v["rTd"])}

    if n == "FC_DL_DiagTransmitterSpanShift":
        raw = v["rZ"] + (v["rMa"] - 4.0) / 16.0 * v["rSpan"]
        cor = raw - v["rE0"] / 100.0 * v["rSpan"]
        return v["rZ"] + (cor - v["rZ"]) / (1.0 + v["rF"] / 100.0), {"rRaw": raw}

    if n == "FC_DL_SilProofTestMaintInterval":
        ptc = v["rPtc"] / 100.0
        pt = v["rLam"] * ptc * v["rMt"]
        return 2.0 * (v["rPfd"] - pt) / (v["rLam"] - v["rLam"] * ptc), {"rPfdPt": pt}

    if n == "FC_DL_BitFieldMaskOffset":
        mask = ((2 ** v["iWidth"]) - 1) << (v["iStart"] % 8)
        return v["iStart"] // 8, {"iBit": v["iStart"] % 8, "dwMask": mask}

    if n == "FC_DL_BatchLotCheckDigit":
        s = str(v["diSerial"]).zfill(6)[::-1]
        tot = sum(int(s[i]) * (2 + i) for i in range(6))
        return tot % 11, {"iSum": tot}

    raise KeyError(n)


AUX = {   # 副输出工程合理区间（闭区间，专抓量级/量纲错）
    "FC_DL_AmmoniaChillerSeparationTemp": {"rNet": (0.0, 12.0)},
    "FC_DL_CrackerCoilResidenceTime": {},
    "FC_DL_VcmInitiatorHalfLifeTemp": {},
    "FC_DL_FreezeDrySublimationRate": {},
    "FC_DL_DetergentRinseResidueCount": {},
    "FC_DL_EnzymeMichaelisRate": {},
    "FC_DL_RailBrakeDistanceReaction": {},
    "FC_DL_BiomassMoistureLhvCorrection": {},
    "FC_DL_LandfillGasGensetFuelRate": {},
    "FC_DL_UhvShuntReactorRating": {"rQc": (100.0, 20000.0)},
    "FC_DL_GasTurbineInletAirCooling": {},
    "FC_DL_EdmDischargeEnergyRoughness": {"rE": (0.1, 1000.0), "rIpk": (1.0, 1000.0)},
    "FC_DL_CompositeCureExothermPeak": {"rDtd": (0.0, 300.0)},
    "FC_DL_CageAquacultureDoBalance": {"rW": (0.1, 1000.0)},
    "FC_DL_ImcLambdaPidGain": {"rTi": (0.1, 3600.0), "rTf": (0.0, 60.0)},
    "FC_DL_ExternalResetBackCalcGain": {"rTt": (0.1, 10000.0)},
    "FC_DL_DiagTransmitterSpanShift": {"rRaw": (-100.0, 2000.0)},
    "FC_DL_SilProofTestMaintInterval": {"rPfdPt": (0.0, 1.0)},
    "FC_DL_BitFieldMaskOffset": {"iBit": (0, 7), "dwMask": (1, 4294967295)},
    "FC_DL_BatchLotCheckDigit": {"iSum": (0, 500)},
}

MAIN_RANGE = {   # 主返回值工程合理区间
    "FC_DL_AmmoniaChillerSeparationTemp": (0.0, 100.0),
    "FC_DL_CrackerCoilResidenceTime": (1.0, 500.0),
    "FC_DL_VcmInitiatorHalfLifeTemp": (0.01, 100.0),
    "FC_DL_FreezeDrySublimationRate": (0.01, 100.0),
    "FC_DL_DetergentRinseResidueCount": (1, 500),
    "FC_DL_EnzymeMichaelisRate": (0.0, 12.0),
    "FC_DL_RailBrakeDistanceReaction": (10.0, 3000.0),
    "FC_DL_BiomassMoistureLhvCorrection": (0.0, 18.5),
    "FC_DL_LandfillGasGensetFuelRate": (0.15, 1.5),
    "FC_DL_UhvShuntReactorRating": (100.0, 20000.0),
    "FC_DL_GasTurbineInletAirCooling": (0.0, 90.0),
    "FC_DL_EdmDischargeEnergyRoughness": (0.01, 10.0),
    "FC_DL_CompositeCureExothermPeak": (150.0, 400.0),
    "FC_DL_CageAquacultureDoBalance": (10.0, 1e6),
    "FC_DL_ImcLambdaPidGain": (0.01, 50.0),
    "FC_DL_ExternalResetBackCalcGain": (0.001, 10.0),
    "FC_DL_DiagTransmitterSpanShift": (-100.0, 1100.0),
    "FC_DL_SilProofTestMaintInterval": (10.0, 87600.0),
    "FC_DL_BitFieldMaskOffset": (0, 4),
    "FC_DL_BatchLotCheckDigit": (0, 10),
}


def main():
    mans = []
    for f in ("r183_written_R194.json", "r183_written_R194D.json"):
        mans += json.load(io.open(os.path.join(BASE, f), encoding="utf-8"))
    bad, nok = [], 0
    for x in mans:
        nm = x["name"]
        txt = io.open(x["path"], encoding="utf-8").read()
        m = RE_ACC.search(txt)
        if not m:
            bad.append("%-44s 无验收向量" % nm)
            continue
        got = float(m.group(1))
        mine, aux = second(nm, VALS[nm])
        int_ret = isinstance(mine, int) and not isinstance(mine, bool)
        if int_ret:
            ok = abs(got - mine) < 1e-9
        else:
            ok = abs(got - mine) <= max(1e-6, abs(mine) * 1e-5)
        if not ok:
            bad.append("%-44s 主返回 头=%s 二实现=%s" % (nm, got, mine))
        lo, hi = MAIN_RANGE[nm]
        if not (lo <= mine <= hi):
            bad.append("%-44s 主返回越工程区间 [%s,%s]：%s" % (nm, lo, hi, mine))
        for k, rng in AUX[nm].items():
            a = aux.get(k)
            if a is None:
                bad.append("%-44s 副输出 %s 未算" % (nm, k))
            elif not (rng[0] <= a <= rng[1]):
                bad.append("%-44s 副输出 %s=%s 越界 %s" % (nm, k, a, rng))
        if not bad or not bad[-1].startswith(nm):
            nok += 1
    for b in bad:
        print("  x", b)
    print("数值回代 %d/%d 一致 ｜ 异常 %d" % (nok, len(mans), len(bad)))
    return 0 if not bad else 1


if __name__ == "__main__":
    sys.exit(main())
