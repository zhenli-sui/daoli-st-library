# -*- coding: utf-8 -*-
"""R199 数值回代：每件用与 body 代数排列不同的独立实现复算主值，与 emit 的 py 向量比对；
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

import _r199_fam  # noqa: E402,F401  注册族
import _r183_fam as RF  # noqa: E402


def load(nm):
    sp = importlib.util.spec_from_file_location(nm, os.path.join(STG, nm + ".py"))
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


P = math.pi


def i_c01(v):
    cu = v["rConc"] * v["rCu"] * 0.01
    fe = v["rConc"] * v["rFe"] * 0.01
    s = v["rConc"] * v["rS"] * 0.01
    smat = s * (1.0 - v["rOx"] * 0.01)
    matte = cu + fe + smat
    return dict(rGrade=cu / matte * 100.0, rMatte=matte, rO2h=(s - smat) * 1000.0 * 0.7 / 24.0)


def i_c02(v):
    kgH = v["rWidth"] * v["rThick"] * 1e-3 * v["rSpeed"] * v["rRho"]
    return dict(rPull=kgH * 24.0 * 1e-3, rHeat=v["rGas"] * v["rLhv"] * 1e3 / kgH,
                rYield=kgH * 24.0 * 1e-3 / v["rMelt"] * 100.0)


def i_c03(v):
    naoh = v["rI"] * v["rCells"] * 1.4925 * v["rEff"] * 0.01
    return dict(rNaOH=naoh, rSaltDecomp=naoh * 1.461 / (v["rFeedNaCl"] * v["rFlow"]) * 100.0,
                rAlkali=naoh / (v["rConc"] * v["rRho"] * 0.01))


def i_c04(v):
    inn = v["rOre"] * v["rGrade"] * 0.01
    loss = v["rGyp"] * v["rGypP2O5"] * 0.01
    return dict(rExtr=(1.0 - loss / inn) * 100.0, rLoss=loss,
                rFilter=v["rGyp"] / v["rArea"] / v["rHours"] * 1000.0)


def i_c05(v):
    return dict(rIntensity=v["rEvap"] / v["rArea"], rSteamRatio=v["rSteam"] / v["rEvap"],
                rBrixRatio=v["rBxOut"] / v["rBxIn"])


def i_c06(v):
    vol = v["rBatch"] / v["rRho"]
    return dict(rFill=v["rBatch"] / (v["rRho"] * v["rChamber"]) * 100.0, rVol=vol,
                rCap=v["rBatch"] / (v["rCycle"] / 3600.0))


def i_c07(v):
    prod = v["rGsm"] * v["rWidth"] * v["rSpeed"] * 0.06
    return dict(rProd=prod, rUnit=v["rGas"] * v["rLhv"] * 1e3 / prod,
                rPerM=v["rGas"] * v["rLhv"] * 1e3 / (v["rWidth"] * v["rSpeed"] * 60.0))


def i_c08(v):
    num = v["rV"] * v["rMlss"]
    den = v["rQw"] * v["rXr"] + v["rQe"] * v["rXe"]
    return dict(rSrt=num / den, rWaste=v["rQw"] * v["rXr"] * 1e-3,
                rMass=v["rV"] * v["rMlss"] * 1e-3)


def i_c09(v):
    area = v["rBags"] * v["rBagArea"]
    diff = (v["rIn"] * 1000.0 - v["rOut"]) / 1000.0
    return dict(rVel=v["rQ"] / (60.0 * area), rArea=area,
                rDust=v["rQ"] * diff * 1e-3, rEff=diff / v["rIn"] * 100.0)


def i_c10(v):
    vol = v["rBench"] * v["rSpacing"] * v["rBurden"] * v["rRho"]
    return dict(rFactor=v["rCharge"] / vol, rVol=vol, rPerM=v["rCharge"] / v["rDepth"])


def i_c11(v):
    bhp = v["rWhp"] + v["rHydro"] - v["rFric"]
    iiw = v["rQ"] / (bhp - v["rRes"])
    return dict(rIiw=iiw, rBhp=bhp, rSpec=iiw / v["rThick"])


def i_c12(v):
    need = v["rMass"] * v["rCp"] * v["rDT"]
    return dict(rTime=need / (v["rP"] * v["rEta"] * 0.01),
                rDensity=v["rP"] / v["rMass"],
                rKwhT=need / (3.6 * v["rMass"]))


def i_c13(v):
    d = v["rD"] * 1e-3
    w = v["rW"] * 1e-3
    area = P * d * w * v["rPor"] * 0.01
    line = P * d * v["rSpeed"] / 60.0
    cap = area * line * v["rBulk"] * v["rFill"] * 0.01 * 0.06
    return dict(rCap=cap, rLine=line, rArea=area, rKwhT=v["rPower"] / cap)


def i_c14(v):
    qn = v["rQ"] * 1000.0 * 9.81
    return dict(rPow=qn * v["rV"] / 60.0 / (v["rEta"] * 0.01) / 1000.0,
                rTorque=qn * v["rDrum"] / 2000.0 / (v["rEta"] * 0.01),
                rDrumSpeed=v["rV"] / (P * v["rDrum"] * 1e-3),
                rNeedRatio=v["rMotor"] * P * v["rDrum"] * 1e-3 / v["rV"])


def i_d01(v):
    full = math.pow(2.0, v["rAdcBits"]) - 1.0
    imax = math.pow(2.0, v["rIntBits"] - 1.0) - 1.0
    scale = v["rRange"] / full
    raw = int(v["rValue"] / scale)
    return dict(rScale=scale, irRaw=raw, rMargin=100.0 * (1.0 - raw / imax),
                rQuantErr=scale * 0.5)


def i_d02(v):
    h = int(math.floor(math.log2(v["rN"])))
    return dict(iHeight=h, iUpMax=h, iDownMax=2 * h, rBuildBound=2.0 * v["rN"])


def i_d03(v):
    tot = v["rSensor"] + v["rFilter"] + v["rScan"] * v["rCycles"] + v["rOutput"] + v["rValve"]
    return dict(rTotal=tot, rMargin=v["rAllow"] - tot, rUtil=tot * 100.0 / v["rAllow"],
                bPass=(v["rAllow"] >= tot))


def i_d04(v):
    load = 100.0 * v["rShaft"] / v["rRated"]
    if load <= 75.0:
        eta = v["rE50"] + (v["rE75"] - v["rE50"]) * (load - 50.0) / 25.0
    else:
        eta = v["rE75"] + (v["rE100"] - v["rE75"]) * (load - 75.0) / 25.0
    inn = v["rShaft"] * 100.0 / eta
    return dict(rLoad=load, rEta=eta, rLoss=inn - v["rShaft"], rIn=inn)


def i_d05(v):
    a1 = 100.0 * v["rMtbf"] / (v["rMtbf"] + v["rMttr"])
    u1 = 1.0 - a1 * 0.01
    u2 = v["rBeta"] * 0.01 * u1 + (1.0 - v["rBeta"] * 0.01) * u1 ** 2
    return dict(rA1=a1, rA2=100.0 * (1.0 - u2), rDownY=u2 * 8760.0)


def i_d06(v):
    return dict(rRatio=v["rN"] / (2.0 * v["rSeg"]),
                rSave=100.0 * (1.0 - 2.0 * v["rSeg"] / v["rN"]),
                rMaxDev=0.5 * v["rDead"], rSegDur=v["rN"] * v["rTs"] / v["rSeg"])


FAMS = ["c01", "c02", "c03", "c04", "c05", "c06", "c07", "c08", "c09", "c10",
        "c11", "c12", "c13", "c14", "d01", "d02", "d03", "d04", "d05", "d06"]
IND = {k: globals()["i_" + k] for k in FAMS}

# —— 副输出工程量级断言（lo, hi, 说明）
AUX = {
    "c01": [("rMatte", 600, 1600, "冰铜量"), ("rO2h", 3000, 15000, "需氧Nm3/h")],
    "c02": [("rPull", 400, 800, "拉引t/d"), ("rYield", 90, 100, "成品率")],
    "c03": [("rSaltDecomp", 50, 99, "盐分解率"), ("rAlkali", 3, 10, "碱液m3/h")],
    "c04": [("rFilter", 300, 1500, "过滤强度"), ("rLoss", 5, 30, "P2O5损失")],
    "c05": [("rSteamRatio", 0.8, 1.6, "汽耗比"), ("rBrixRatio", 3, 8, "浓缩倍数")],
    "c06": [("rVol", 100, 250, "胶料体积"), ("rCap", 2000, 6000, "小时产能")],
    "c07": [("rProd", 400, 1500, "产量"), ("rPerM", 500, 2000, "面积热耗")],
    "c08": [("rWaste", 500, 3000, "排泥干量"), ("rMass", 10000, 60000, "系统泥量")],
    "c09": [("rArea", 1000, 3000, "过滤面积"), ("rDust", 500, 5000, "捕尘"),
            ("rEff", 99, 100, "效率")],
    "c10": [("rVol", 300, 1200, "崩矿量"), ("rPerM", 5, 20, "延米装药")],
    "c11": [("rBhp", 15, 40, "井底流压"), ("rSpec", 5, 40, "比吸水指数")],
    "c12": [("rDensity", 20, 200, "功率密度"), ("rKwhT", 50, 400, "单位电耗")],
    "c13": [("rLine", 5, 15, "线速度"), ("rArea", 0.01, 0.2, "开孔面积"),
            ("rKwhT", 5, 40, "吨电耗")],
    "c14": [("rTorque", 10000, 150000, "卷筒扭矩"), ("rDrumSpeed", 2, 12, "卷筒转速"),
            ("rNeedRatio", 50, 400, "所需传动比")],
    "d01": [("rMargin", 50, 99, "溢出裕度"), ("rQuantErr", 0.001, 0.1, "量化误差"),
            ("irRaw", 100, 30000, "原始码")],
    "d02": [("iUpMax", 1, 20, "上浮次数"), ("iDownMax", 2, 40, "下沉次数"),
            ("rBuildBound", 100, 100000, "建堆上界")],
    "d03": [("rMargin", 0, 5000, "裕度"), ("rUtil", 10, 100, "占用率")],
    "d04": [("rEta", 80, 100, "效率"), ("rLoss", 0.5, 10, "损耗"), ("rIn", 10, 100, "输入")],
    "d05": [("rA2", 99, 100, "冗余可用度"), ("rDownY", 0, 50, "年停机")],
    "d06": [("rSave", 50, 99, "节省率"), ("rMaxDev", 0.01, 5, "最大偏差"),
            ("rSegDur", 5, 120, "线段时长")],
}


def main():
    items = []
    for nm in ("_r199_c", "_r199_d"):
        items += load(nm).ITEMS
    nok = 0
    bad = []
    for it in items:
        fam, name, vec = it[0], it[1], it[6]
        f = RF.FAMS[fam]
        pyv = eval(f["py"], {"__builtins__": {}, "math": math, "min": min, "max": max,
                             "int": int, "float": float, "abs": abs, "round": round},
                   dict(vec))
        ov = IND[fam](vec)
        cand = [(abs(ov[k] - pyv), k) for k in ov if isinstance(ov[k], (int, float))]
        diff, kk = min(cand)
        rel = diff / max(1e-12, abs(pyv))
        line = "%-34s 主值=%-14.6f (独立 %s) rel=%.2e" % (name, pyv, kk, rel)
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
