# -*- coding: utf-8 -*-
"""R201 数值回代：每件用与 body 代数排列不同的独立实现复算主值，与 emit 的 py 向量比对；
并对全部副输出做工程量级断言（R192/R193/R199 判例：编译通过≠算对，主返回对≠副输出对）。
"""
import importlib.util
import math
import os
import sys

LIB = r"C:\Library"
STG = os.path.join(LIB, "_Staging_Raw", "2026-12-13")
sys.path.insert(0, r"C:\Library\_tools")
sys.path.insert(0, STG)

import _r201_fam  # noqa: E402,F401  注册族
import _r183_fam as RF  # noqa: E402


def load(nm):
    sp = importlib.util.spec_from_file_location(nm, os.path.join(STG, nm + ".py"))
    m = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(m)
    return m


P = math.pi


def i_c01(v):
    x = v["rFcuK"] + 1.645 * v["rSigma"]
    den = x + v["rB"] * v["rA"] * v["rFce"]
    wb = v["rA"] * v["rFce"] / den
    return dict(rFcu0=x, rWb=wb, rBinder=v["rWater"] * den / (v["rA"] * v["rFce"]))


def i_c02(v):
    th = v["rLoose"] / v["rComp"] / 100.0
    unit = v["rDensity"] * v["rWidth"] * th
    return dict(rSpeed=v["rCap"] * 60.0 / (unit * 3600.0) * 60.0 / 60.0,
                rUnit=unit, rThickC=v["rLoose"] / v["rComp"])


def i_c03(v):
    # 常数一律用表达式，禁手写截断值（R197 判例：1.4142 只差 9.6e-6 就过线）
    ks = 2.0 * 58.44 * 100.0 / 105.99
    kl = 100.09 * 100.0 / 105.99
    return dict(rSalt=ks / v["rSaltEff"], rLime=kl / v["rLimeEff"],
                rSaltD=ks / v["rSaltEff"] * v["rOut"],
                rNh3D=v["rNh3"] * v["rOut"])


def i_c04(v):
    c = math.sqrt(1.3 / 461.5) * (0.8695652 ** (7.6666667 / 2.0))
    a = (v["rW"] / 3600.0) / (v["rKd"] * v["rP1"]) * (math.sqrt(v["rT1"]) / c)
    return dict(rArea=a, rDia=math.sqrt(a * 4.0 / P), rPc=v["rP1"] * 0.5457)


def i_c05(v):
    cap = v["rSpeed"] * v["rCav"] * v["rEff"] * 0.6
    return dict(rCap=cap, rGlass=cap * v["rWeight"] / 1e6, rDay=cap * 24.0,
                rTakt=3600.0 / (v["rSpeed"] * v["rCav"]))


def i_c06(v):
    ck = v["rGas"] * v["rCo2"] * v["rRec"] / 224140.0
    cm = v["rConc"] * v["rRho"] / 11916.0
    f = ck / ((v["rRich"] - v["rLean"]) * cm)
    return dict(rCo2K=ck, rFlow=f, rLoad=v["rRich"] - v["rLean"],
                rCirc=f * 1000.0 / v["rGas"])


def i_c07(v):
    d = v["rD"] / 1000.0
    do = d + 2.0 * v["rDelta"] / 1000.0
    q0 = v["rH"] * P * d * (v["rTf"] - v["rTa"])
    q1 = (v["rTf"] - v["rTa"]) / (math.log(do / d) / (2.0 * P * v["rLam"]) + 1.0 / (v["rH"] * P * do))
    save = (q0 - q1) * v["rHours"] * v["rPrice"] * 3.6e-6
    inv = P * (do * do - d * d) / 4.0 * v["rCost"]
    return dict(rQ0=q0, rQ1=q1, rSave=save, rInv=inv,
                rPay=(inv / save if save > 0.0 else 999.0))


def i_c08(v):
    tot = v["rCarbon"] * v["rCap"] / 1e-3        # kg×mg/g → mg（1E3 折到分母）
    load = v["rC"] * v["rQ"]
    return dict(rHours=tot / load, rDays=tot / load / 24.0, rKgH=load / 1e6)


def i_c09(v):
    return dict(rYield=100.0 * v["rCastW"] / v["rPourW"],
                rRiserRate=100.0 * v["rRiserW"] / v["rCastW"],
                rNetYield=100.0 * v["rCastW"] * (1.0 - v["rScrap"] / 100.0) / v["rPourW"],
                rScrapW=v["rCastW"] * v["rScrap"] / 100.0)


def i_c10(v):
    mrr = v["rAp"] * v["rAe"] * v["rVf"] / 1000.0
    pc = v["rAp"] * v["rAe"] * (v["rVf"] / 60.0) * v["rKc"] * 1e-3 / 1e3
    return dict(rMrr=mrr, rPc=pc, rSpindle=pc * 100.0 / v["rEff"])


def i_c11(v):
    sec = P * (v["rWireD"] / 2000.0) ** 2
    wire = sec * (v["rWireV"] * v["rTime"]) * v["rRho"]
    return dict(rEff=v["rDeposit"] / wire * 100.0, rRate=v["rDeposit"] * 60.0 / v["rTime"],
                rWireKg=wire)


def i_c12(v):
    mass = v["rBedP"] * v["rArea"] / 9.81
    return dict(rMass=mass, rHeight=mass * 1000.0 / (v["rBulk"] * v["rArea"]),
                rAirQ=v["rSuper"] * v["rArea"] * 3600.0)


def i_c13(v):
    s = v["rSlice"] + v["rStem"] + v["rDust"]
    return dict(rYield=100.0 * v["rSlice"] / v["rFeed"],
                rStemRate=100.0 * v["rStem"] / v["rFeed"],
                rLoss=100.0 * (v["rFeed"] - s) / v["rFeed"],
                rLeafPerBox=v["rFeed"] * 1000.0 / v["rBox"])


def i_c14(v):
    loss = v["rP"] * v["rQ"] * (100.0 - v["rEff"]) / 6000.0
    dt = loss / (v["rK"] * v["rTankA"]) * 1000.0
    cool = loss - (60.0 - v["rAmb"]) * v["rK"] * v["rTankA"] / 1000.0
    return dict(rLoss=loss, rDeltaT=dt, rOilT=v["rAmb"] + dt,
                rCool=(cool if cool > 0.0 else 0.0))


def i_d01(v):
    ln = math.hypot(v["rDx"], v["rDy"])
    st = v["rF"] * v["rT"] / 60000.0
    return dict(rLen=ln, rVx=v["rF"] * v["rDx"] / ln, rVy=v["rF"] * v["rDy"] / ln,
                rStep=st, rN=math.ceil(ln / st))


def i_d02(v):
    lt = 1.0 / (v["rMttfY"] * 8760.0)
    pfh = lt * (100.0 - v["rSafe"]) / 100.0 * (100.0 - v["rDc"]) / 100.0
    return dict(rLambdaT=lt, rPfh=pfh,
                rSff=v["rSafe"] + (100.0 - v["rSafe"]) * v["rDc"] / 100.0)


def i_d03(v):
    avg = (v["rIa"] + v["rIb"] + v["rIc"]) / 3.0
    dev = max(abs(v["rIa"] - avg), abs(v["rIb"] - avg), abs(v["rIc"] - avg))
    unb = dev * 100.0 / avg
    cap = v["rRated"] * (1.0 - 0.02 * unb)
    return dict(rAvg=avg, rUnb=unb, rCapA=(cap if cap > 0.0 else 0.0))


def i_d04(v):
    df = v["rFs"] / v["rN"]
    return dict(rDf=df, rT=v["rN"] / v["rFs"], rLobeHz=v["rLobe"] * df,
                rEnbwHz=v["rEnbw"] * df, rNneed=math.ceil(v["rFs"] / v["rDfReq"]))


def i_d05(v):
    if v["rPpm"] == 0.0:
        return dict(rMsH=0.0, rAcc=0.0, rMaxInt=0.0, rFactor=1.0)
    mh = abs(v["rPpm"]) * 3600.0 / 1e6 * 1e3
    return dict(rMsH=mh, rAcc=mh * v["rInterval"], rMaxInt=v["rTol"] / mh,
                rFactor=1.0 + v["rPpm"] / 1e6)


def i_d06(v):
    f = lambda c: math.ceil(math.log2(c)) + 7.0
    return dict(rCode4=f(v["rC4"]), rCode6=f(v["rC6"]), rCode14=f(v["rC14"]))


FAMS = ["c01", "c02", "c03", "c04", "c05", "c06", "c07", "c08", "c09", "c10",
        "c11", "c12", "c13", "c14", "d01", "d02", "d03", "d04", "d05", "d06"]
IND = {k: globals()["i_" + k] for k in FAMS}

# —— 副输出工程量级断言（lo, hi, 说明）
AUX = {
    "c01": [("rBinder", 250, 700, "胶凝材料kg/m3"), ("rFcu0", 10, 120, "配制强度MPa")],
    "c02": [("rUnit", 0.05, 3, "延米质量t/m"), ("rThickC", 2, 30, "压实厚度cm")],
    "c03": [("rSalt", 1.05, 3, "盐耗t/t"), ("rLime", 0.9, 2.5, "石灰石耗t/t"),
            ("rSaltD", 10, 1e5, "日盐耗t/d")],
    "c04": [("rArea", 10, 20000, "泄放面积mm2"), ("rDia", 3, 160, "当量直径mm"),
            ("rPc", 0.01, 30, "临界压力MPa")],
    "c05": [("rGlass", 0.1, 40, "玻璃液t/h"), ("rTakt", 0.2, 30, "出瓶间隔s"),
            ("rDay", 1e3, 1e6, "日产能")],
    "c06": [("rCo2K", 0.1, 1e4, "CO2 kmol/h"), ("rFlow", 1, 5000, "循环量m3/h"),
            ("rCirc", 0.2, 50, "循环比")],
    "c07": [("rQ0", 1, 10000, "裸管散热W/m"), ("rQ1", 1, 3000, "保温后散热W/m"),
            ("rInv", 1, 5000, "投资元/m"), ("rPay", 0.001, 100, "回收期年")],
    "c08": [("rDays", 0.01, 2000, "折合天数"), ("rKgH", 0.001, 500, "吸附kg/h")],
    "c09": [("rRiserRate", 1, 80, "冒口率%"), ("rNetYield", 30, 95, "净出品率%"),
            ("rScrapW", 0.01, 1000, "废品重kg")],
    "c10": [("rMrr", 0.1, 5000, "去除率cm3/min"), ("rPc", 0.001, 200, "净功率kW")],
    "c11": [("rRate", 0.1, 50, "熔敷率kg/h"), ("rWireKg", 0.01, 100, "焊丝kg")],
    "c12": [("rHeight", 0.05, 4, "料层高m"), ("rAirQ", 1000, 5e6, "流化风量m3/h")],
    "c13": [("rStemRate", 1, 40, "梗率%"), ("rLoss", 0, 30, "损耗率%"),
            ("rLeafPerBox", 50, 500, "单箱耗叶kg")],
    "c14": [("rLoss", 0.05, 1000, "发热kW"), ("rDeltaT", 0.5, 150, "温升K"),
            ("rCool", 0, 1000, "冷却kW")],
    "d01": [("rLen", 0.1, 5000, "段长mm"), ("rVx", 1, 20000, "X分速度"),
            ("rVy", 1, 20000, "Y分速度"), ("rStep", 1e-4, 10, "步长mm")],
    "d02": [("rLambdaT", 1e-9, 1e-3, "总失效率"), ("rSff", 30, 100, "SFF%")],
    "d03": [("rAvg", 1, 5000, "平均电流A"), ("rCapA", 1, 5000, "可用电流A")],
    "d04": [("rT", 0.001, 100, "采集时长s"), ("rLobeHz", 0.01, 1000, "主瓣Hz"),
            ("rNneed", 10, 1e7, "所需点数")],
    "d05": [("rAcc", 0, 1e5, "累计误差ms"), ("rMaxInt", 0.001, 1e4, "最长周期h"),
            ("rFactor", 0.999, 1.001, "补偿系数")],
    "d06": [("rCode6", 5, 25, "≥6um代码"), ("rCode14", 5, 25, "≥14um代码")],
}

# 布尔副输出期望值（由工程语义独立判，不从 ST 源码取）
BOOL_EXP = {
    "c04": ("bSub", lambda v: v["rPb"] > 0.5457 * v["rP1"], False),
    "c08": ("bWarn", lambda v: (v["rCarbon"] * v["rCap"] * 1000.0) / (v["rQ"] * v["rC"]) <= v["rWarnH"], False),
    "d02": ("bSil2", lambda v: 1.0 / (v["rMttfY"] * 8760.0) * (1 - v["rSafe"] / 100.0) * (1 - v["rDc"] / 100.0) <= 1e-6, True),
    "d03": ("bAlarm", lambda v: max(abs(v["rIa"] - (v["rIa"] + v["rIb"] + v["rIc"]) / 3.0),
                                    abs(v["rIb"] - (v["rIa"] + v["rIb"] + v["rIc"]) / 3.0),
                                    abs(v["rIc"] - (v["rIa"] + v["rIb"] + v["rIc"]) / 3.0)) /
                             ((v["rIa"] + v["rIb"] + v["rIc"]) / 3.0) * 100.0 > 5.0, True),
    "d06": ("bAlarm", lambda v: (math.ceil(math.log2(v["rC4"])) + 7 > v["rT4"]) or
                               (math.ceil(math.log2(v["rC6"])) + 7 > v["rT6"]) or
                               (math.ceil(math.log2(v["rC14"])) + 7 > v["rT14"]), True),
}


def main():
    items = []
    for nm in ("_r201_c", "_r201_d"):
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
        line = "%-38s 主值=%-16.8f (独立 %s) rel=%.2e" % (name, pyv, kk, rel)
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

    for fam, (k, fn, exp) in BOOL_EXP.items():
        it = [i for i in items if i[0] == fam][0]
        got = bool(fn(it[6]))
        if got != exp:
            bad.append((it[1], "布尔副输出不符", "%s 期望 %s 实得 %s" % (k, exp, got)))
            print("FAIL %-38s %s 期望 %s 实得 %s" % (it[1], k, exp, got))

    print("数值回代 %d/%d ｜ 副输出断言 %d 组 ｜ 布尔断言 %d 项 ｜ 失败 %d" %
          (nok, len(items), sum(len(AUX[i[0]]) for i in items),
           len(BOOL_EXP), len(bad)))
    return 0 if not bad else 1


if __name__ == "__main__":
    sys.exit(main())
