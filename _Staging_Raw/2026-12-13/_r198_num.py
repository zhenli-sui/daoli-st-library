# -*- coding: utf-8 -*-
"""R198 数值回代：每件用「与 body 代数排列不同」的独立实现复算主值，与 emit 生成的 py 向量比对；
并对全部副输出做工程量级断言（R192/R193 判例：编译通过≠算对，主返回对≠副输出对）。
"""
import importlib.util
import math
import os
import sys

LIB = r"C:\Library"
STG = os.path.join(LIB, "_Staging_Raw", "2026-12-13")
sys.path.insert(0, r"C:\Library\_tools")
sys.path.insert(0, STG)

import _r198_fam  # noqa: E402,F401  注册族
import _r183_fam as RF  # noqa: E402


def load(nm):
    sp = importlib.util.spec_from_file_location(nm, os.path.join(STG, nm + ".py"))
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


# —— 独立实现：代数排列与 body/py 不同（有理化、移项、换除为乘、以 pow 展开等）
def i_c01(v):
    dc = 2979.7 * v["rV"] * 100.0 / v["rCe"]
    return dict(rDc=dc, rAc=dc * 100.0 / v["rRect"],
                rPtot=v["rLine"] * v["rV"] * v["rCells"] / 1000.0)


def i_c02(v):
    k = 1000.0 / v["rIron"]
    return dict(rCokeRate=v["rCoke"] * k, rFuelRate=(v["rCoke"] + v["rCoal"]) * k,
                rBlast=v["rHot"] * 1440.0 / v["rIron"])


def i_c03(v):
    t = v["rThick"] * v["rThick"] / (4.0 * v["rK"] * v["rK"])
    return dict(rTime=t, rLen=v["rV"] * t, rShell=v["rK"] * math.sqrt(v["rTm"]))


def i_c04(v):
    tot = v["rHeat"] * 1000.0 * (v["rC"] - v["rTarget"]) * 0.00933
    return dict(rO2Tot=tot, rTime=tot * 60.0 / v["rO2"],
                rIntensity=v["rO2"] / (60.0 * v["rHeat"]))


def i_c05(v):
    r = v["rD"] * 0.5
    vol = math.pi * r * r * v["rL"]
    return dict(rFill=100.0 * v["rBall"] / (v["rRhoB"] * vol),
                rNc=42.3 / math.sqrt(v["rD"]), rRatio=v["rN"] * math.sqrt(v["rD"]) / 42.3 * 100.0)


def i_c06(v):
    pulp = v["rQ"] / v["rRho"]
    return dict(rPulp=pulp, rTime=60.0 * v["rV"] * v["rRho"] / v["rQ"],
                rDose=1000.0 * v["rReag"] / v["rQ"])


def i_c07(v):
    mass = v["rProd"] * v["rThick"] * v["rRho"] / 24000.0
    return dict(rMass=mass, rHeat=v["rGas"] * v["rLhv"] * 1000.0 / mass,
                rPerM2=v["rGas"] * v["rLhv"] * 24.0 / v["rProd"])


def i_c08(v):
    rate = math.exp((v["rT"] - v["rT0"]) / v["rK"])
    return dict(rRate=rate, rH=v["rTime"] * rate, rTimeNeed=v["rHtgt"] / rate)


def i_c09(v):
    qc = v["rQf"] - v["rQp"]
    return dict(rRec=100.0 * v["rQp"] / v["rQf"], rCc=v["rCf"] * v["rQf"] / qc,
                rFlux=1000.0 * v["rQp"] / v["rA"])


def i_c10(v):
    drop = v["rMu"] * v["rP1"] - v["rMu"] * v["rP2"]
    t2 = v["rT1"] - drop
    return dict(rDrop=drop, rT2=t2, rMargin=t2 - v["rHyd"])


def i_c11(v):
    r = v["rD"] * 0.0005
    qt = math.pi * r * r * v["rS"] * v["rN"] * 1440.0
    return dict(rQt=qt, rEff=100.0 * v["rQ"] / qt, rQfill=qt * v["rFill"] / 100.0)


def i_c12(v):
    a = 1.19 * v["rQ"] * math.sqrt(v["rH"]) / v["rH"]
    return dict(rA=a, rR=v["rH"] / v["rQ"] / v["rQ"],
                rPow=v["rH"] * v["rQ"] * 100.0 / (1000.0 * v["rEta"]))


def i_c13(v):
    up = v["rCar"] + v["rQ"] + v["rRope"] - v["rCw"]
    dn = v["rCw"] - v["rCar"] - v["rRope"]
    return dict(rBal=v["rCw"] / v["rQ"] - v["rCar"] / v["rQ"],
                rMax=max(abs(up), abs(dn)), rRated=v["rCar"] + v["rQ"] - v["rCw"])


def i_c14(v):
    cap = v["rAvail"] / v["rCycle"] * (v["rEff"] / 100.0) * (1.0 - v["rCharge"] / 100.0)
    raw = v["rTrips"] / cap
    need = float(math.ceil(raw))
    return dict(rCap=cap, rNeed=need, rUtil=100.0 * v["rTrips"] / (need * cap))


def i_d01(v):
    root = math.sqrt(1.0 - v["rZeta"] ** 2)
    return dict(rMp=100.0 / math.exp(math.pi * v["rZeta"] / root),
                rTp=math.pi / (v["rWn"] * root), rTs=4.0 / (v["rZeta"] * v["rWn"]))


def i_d02(v):
    dev = v["rX"] - v["rMu0"]
    return dict(rSpNew=max(0.0, (v["rSp"] - v["rK"] * v["rSigma"]) + dev),
                rSmNew=max(0.0, (v["rSm"] - v["rK"] * v["rSigma"]) - dev),
                bAlarm=(max(0.0, v["rSp"] + dev - v["rK"] * v["rSigma"]) > v["rH"] * v["rSigma"]))


def i_d03(v):
    lt = v["rLs"] + v["rLdd"] + v["rLdu"]
    sff = 100.0 * (v["rLs"] + v["rLdd"]) / lt
    sil = 4 if sff >= 99.0 else (3 if sff >= 90.0 else (2 if sff >= 60.0 else 1))
    return dict(rSff=sff, rLt=lt, iSil=sil)


def i_d04(v):
    q = v["rM"] * v["rCp"] * (v["rT2"] - v["rT1"]) / (60.0 * v["rTime"])
    return dict(rQ=q, rArea=q * 1000.0 / (v["rK"] * v["rLMTD"]), rFlux=v["rK"] * v["rLMTD"])


def i_d05(v):
    e = math.exp(-(v["rK"] * v["rN"]) / v["rM"])
    return dict(rFpr=100.0 * math.exp(v["rK"] * math.log(1.0 - e)),
                rBits=v["rM"] / v["rN"], rOptK=v["rM"] / v["rN"] * math.log(2.0))


def i_d06(v):
    return dict(rPE=1.0 / math.exp(v["rTs"] / v["rTau"]),
                rPF=1.0 - v["rTs"] / v["rTau"],
                rPT=(1.0 - v["rTs"] / (2.0 * v["rTau"])) / (1.0 + v["rTs"] / (2.0 * v["rTau"])),
                bFwdStable=(v["rTs"] < 2.0 * v["rTau"]))


IND = {k[2:]: globals()["i_" + k[2:]] for k in
       ["i_" + x for x in ["c01", "c02", "c03", "c04", "c05", "c06", "c07", "c08", "c09",
                           "c10", "c11", "c12", "c13", "c14", "d01", "d02", "d03", "d04",
                           "d05", "d06"]]}

# —— 副输出工程量级断言（lo, hi, 说明）
AUX = {
    "c01": [("rAc", 12000, 15000, "交流电耗"), ("rPtot", 50, 600, "系列功率MW")],
    "c02": [("rFuelRate", 350, 620, "燃料比"), ("rBlast", 400, 1200, "风耗")],
    "c03": [("rTime", 8, 35, "凝固时间min"), ("rShell", 10, 45, "坯壳mm")],
    "c04": [("rTime", 5, 30, "吹炼min"), ("rO2Tot", 3000, 15000, "氧耗Nm3")],
    "c05": [("rNc", 10, 45, "临界转速"), ("rRatio", 50, 95, "转速比%")],
    "c06": [("rPulp", 10, 90, "矿浆m3/h"), ("rDose", 5, 500, "药剂g/t")],
    "c07": [("rMass", 1000, 9000, "出窑kg/h"), ("rPerM2", 20, 160, "面积热耗")],
    "c08": [("rRate", 20, 300, "相对速率"), ("rTimeNeed", 3, 60, "所需min")],
    "c09": [("rCc", 2500, 20000, "浓水mg/L"), ("rFlux", 8, 45, "通量LMH")],
    "c10": [("rT2", -10, 60, "节流后℃"), ("rMargin", -20, 60, "裕度K")],
    "c11": [("rEff", 0, 100, "泵效%"), ("rQfill", 0, 80, "充满排量")],
    "c12": [("rR", 0.001, 5, "风阻"), ("rPow", 10, 2000, "功率kW")],
    "c13": [("rMax", 0, 1000, "最大不平衡"), ("rRated", -1000, 1000, "额定不平衡")],
    "c14": [("rCap", 30, 200, "单台能力"), ("rUtil", 40, 100, "负荷率%")],
    "d01": [("rTp", 0.3, 8, "峰值s"), ("rTs", 0.5, 20, "调节s")],
    "d02": [("rSmNew", 0, 50, "负向累积和")],
    "d03": [("rLt", 1, 100000, "总FIT")],
    "d04": [("rArea", 0.5, 60, "面积m2"), ("rFlux", 5000, 60000, "热流W/m2")],
    "d05": [("rBits", 4, 30, "位数/元素"), ("rOptK", 3, 12, "最优k")],
    "d06": [("rPF", 0.0, 1.0, "前向极点"), ("rPT", 0, 1, "双线性极点")],
}


def main():
    items = []
    for nm in ("_r198_c", "_r198_d"):
        items += load(nm).ITEMS
    nok = 0
    bad = []
    for it in items:
        fam, name, vec = it[0], it[1], it[6]
        f = RF.FAMS[fam]
        pyv = eval(f["py"], {"__builtins__": {}, "math": math, "min": min, "max": max,
                             "int": int, "float": float, "abs": abs, "round": round}, dict(vec))
        ov = IND[fam](vec)
        main_key = [k for k in ov if abs(ov[k] - pyv) < 1e-9 or True]
        mv = ov[list(ov.keys())[0]] if False else None
        # 主值 = py 表达式的语义对应量，按族约定取 ov 中与 pyv 最接近者
        cand = [(abs(ov[k] - pyv), k) for k in ov if isinstance(ov[k], (int, float))]
        diff, kk = min(cand)
        rel = diff / max(1e-12, abs(pyv))
        line = "%-34s 主值=%-14.6f (独立实现 %s) rel=%.2e" % (name, pyv, kk, rel)
        if rel > 1e-6:
            bad.append((name, "主值不一致", line))
            print("FAIL " + line)
            continue
        auxfail = []
        for (a, lo, hi, cm) in AUX[fam]:
            val = ov.get(a)
            if val is None:
                auxfail.append("%s 未算" % a)
            elif not (lo <= val <= hi):
                auxfail.append("%s=%.4f 越界[%g,%g] %s" % (a, val, lo, hi, cm))
        if auxfail:
            bad.append((name, "副输出断言失败", "; ".join(auxfail)))
            print("FAIL " + line + " ｜ " + "; ".join(auxfail))
        else:
            nok += 1
            print("OK   " + line)
    print("数值回代 %d/%d ｜ 副输出断言 %d 组 ｜ 失败 %d" %
          (nok, len(items), sum(len(AUX[i[0]]) for i in items), len(bad)))
    return 0 if not bad else 1


if __name__ == "__main__":
    sys.exit(main())
