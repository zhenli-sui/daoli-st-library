# -*- coding: utf-8 -*-
"""R96 复裁 L3 数值回代台（S4 自建；dl_gate.py 无 --numeric 实现，见报告 §系统性发现）

REAL = IEC 61131-3 REAL = IEEE-754 binary32，用 struct 逐运算量化，
以复现「有限但过大 → Inf」的真实单精度行为。
不读写任何业务 .st 文件。
"""
import struct
import math

INF = float("inf")


def f32(x):
    """把 Python float 量化为 binary32（溢出为 ±inf，符合 IEC REAL 行为）"""
    try:
        return struct.unpack("f", struct.pack("f", x))[0]
    except OverflowError:
        return INF if x > 0 else -INF


def nan(x):
    return isinstance(x, float) and math.isnan(x)


def nonfinite(x):
    """R19 非有限双判：NaN 自反 或 差值非零（Inf）"""
    return nan(x) or f32(f32(x) - f32(x)) != 0.0


# ---------------- A) FC_DL_MsaLinearityCalc ----------------
def msa_linearity(afRef, afBias, nCount):
    """按源码 L45-121 逐行复算，返回 (ret, fIntercept, fPctLin, bOk, bBad, eErr)"""
    ret, fInt, fPct = f32(0.0), f32(0.0), f32(0.0)
    bOk, bBad, eErr = False, False, "0"
    nUse = nCount
    if nUse < 2:
        return ret, fInt, fPct, bOk, True, "1202"
    if nUse > 10:
        nUse = 10
        eErr = "1202"
    # L63-70 元素双判
    for i in range(nUse):
        if nonfinite(afRef[i]) or nonfinite(afBias[i]):
            return ret, fInt, fPct, bOk, True, "1201"
    # L73-76 累加
    sX, sY = f32(0.0), f32(0.0)
    for i in range(nUse):
        sX = f32(sX + afRef[i])
        sY = f32(sY + afBias[i])
    mX = f32(sX / f32(float(nUse)))
    mY = f32(sY / f32(float(nUse)))
    # L81-85 平方和/交叉和
    sxx, sxy = f32(0.0), f32(0.0)
    for i in range(nUse):
        dx = f32(afRef[i] - mX)
        sxx = f32(sxx + f32(dx * dx))
        sxy = f32(sxy + f32(dx * f32(afBias[i] - mY)))
    # L88-98 中间量闸（新增）
    if any(nonfinite(v) for v in (sxx, sxy, mX, mY)):
        return f32(0.0), f32(0.0), f32(0.0), bOk, True, "1201-mid"
    if sxx <= 0.0:
        return ret, fInt, fPct, bOk, True, "1203"
    slope = f32(sxy / sxx)
    fInt = f32(mY - f32(slope * mX))
    fPct = f32(100.0 * abs(slope))
    # L109-118 出口复检（新增）
    if any(nonfinite(v) for v in (slope, fInt, fPct)):
        return f32(0.0), f32(0.0), f32(0.0), bOk, True, "1201-exit"
    return slope, fInt, fPct, True, False, eErr


# ---------------- B) FC_DL_BissFrameTimeCalc ----------------
K_MS_MAX, K_S_TO_US, K_S_TO_MS = f32(2.0e9), f32(1.0e6), f32(1.0e3)
N_BIT_MAX, K_HZ_MIN, K_HZ_MAX = 4096, f32(1.0e3), f32(1.0e9)


def biss_frame_time(fClockHz, nBitLen, fTimeRatio):
    """按源码 L47-109 逐行复算，返回 dict（出口值 + 标志 + 码）"""
    o = dict(ret=f32(0.0), tFrame=0, fFrameUs=f32(0.0), fTimeUs=f32(0.0),
             tTimeout=0, bSat=False, bOk=False, bBad=False, eErr="0")
    fClockHz, fTimeRatio = f32(fClockHz), f32(fTimeRatio)
    if nonfinite(fClockHz) or nonfinite(fTimeRatio):
        o.update(bBad=True, eErr="0E01-in")
        return o
    if (fClockHz < K_HZ_MIN or fClockHz > K_HZ_MAX or nBitLen < 1
            or nBitLen > N_BIT_MAX or fTimeRatio <= 0.0):
        o.update(bBad=True, eErr="0E02")
        return o
    sec = f32(f32(float(nBitLen)) / fClockHz)
    us = f32(sec * K_S_TO_US)
    ms = f32(sec * K_S_TO_MS)
    tus = f32(us * fTimeRatio)
    tms = f32(ms * fTimeRatio)
    if any(nonfinite(v) for v in (sec, us, ms, tus, tms)):
        o.update(bBad=True, eErr="0E01-mid")
        return o
    if ms > K_MS_MAX:
        ms = K_MS_MAX
        o.update(bSat=True, eErr="0E03")
    if tms > K_MS_MAX:
        tms = K_MS_MAX
        o.update(bSat=True, eErr="0E03")
    o.update(ret=sec, fFrameUs=us, fTimeUs=tus,
             tFrame=int(f32(ms)), tTimeout=int(f32(tms)), bOk=True)
    return o


# ---------------- C) FC_DL_ImpedanceReversalGuardCalc ----------------
def reversal_guard(fForceNow, fForcePrev, fSlopePrev, fDtSec, fRevThr, nTripPrev):
    ret, bTrip, bEdge, nCnt, fSlope = False, False, False, 0, f32(0.0)
    bOk, bBad, eErr = False, False, "0"
    vals = [f32(v) for v in (fForceNow, fForcePrev, fSlopePrev, fDtSec, fRevThr)]
    fForceNow, fForcePrev, fSlopePrev, fDtSec, fRevThr = vals
    if any(nonfinite(v) for v in (fForceNow, fForcePrev, fSlopePrev)):
        return dict(ret=False, bTrip=False, fSlope=f32(0.0), bOk=False, bBad=True,
                    eErr="1101-in", nTripCnt=0)
    if (nonfinite(fDtSec) or nonfinite(fRevThr) or fDtSec <= 0.0 or fRevThr <= 0.0):
        return dict(ret=True, bTrip=True, fSlope=f32(0.0), bOk=False, bBad=True,
                    eErr="1102", nTripCnt=nTripPrev)
    n = max(0, nTripPrev)
    df = f32(fForceNow - fForcePrev)
    slope = f32(df / fDtSec)
    if nonfinite(slope):
        return dict(ret=False, bTrip=False, fSlope=f32(0.0), bOk=False, bBad=True,
                    eErr="1101-slope", nTripCnt=0)
    flip = (fSlopePrev > 0.0 and slope < 0.0) or (fSlopePrev < 0.0 and slope > 0.0)
    trip = flip and (f32(abs(df)) >= fRevThr)
    if trip:
        if n < 32767:
            n += 1
        bEdge = True
        eErr = "1103"
    return dict(ret=trip, bTrip=trip, bEdge=bEdge, nTripCnt=n, fSlope=slope,
                bOk=True, bBad=False, eErr=eErr)


# ---------------- D) FC_DL_BinaryToThermometerWord ----------------
def binary_to_thermometer(nIdx, nWidth, bMsbFirst=False):
    """按源码 L38-91 逐行复算（WORD=16 位）"""
    ret, nOnBits, bSat, bOk, bBad, eErr = 0, 0, False, False, False, "0"
    if nIdx < 0:
        return dict(ret=0, nOnBits=0, bSat=False, bOk=False, bBad=True, eErr="0B01")
    if nWidth < 1 or nWidth > 16:
        return dict(ret=0, nOnBits=0, bSat=False, bOk=False, bBad=True, eErr="0B02")
    if nIdx >= nWidth:
        nOn, bSat, eErr = nWidth, True, "0B03"
    else:
        nOn = nIdx + 1
    nOnBits = nOn
    wFwd, wBit = 0, 1
    for i in range(16):
        if i < nOn:
            wFwd |= wBit
        wBit = (wBit << 1) & 0xFFFF
    if bMsbFirst:
        wRev = 0
        for i in range(16):
            src = 15 - i
            wBit = (1 << src) & 0xFFFF
            if (wFwd & wBit) != 0:
                wRev |= (1 << i) & 0xFFFF
        ret = wRev
    else:
        ret = wFwd
    return dict(ret=ret, nOnBits=nOnBits, bSat=bSat, bOk=True, bBad=False, eErr=eErr)


# ---------------- E) FB_DL_OneHotSelectorSeq 扫描内核 ----------------
def onehot_scan(nStartBit, nEndBit, nWidth, bWrap, bDirUp, max_ticks=200):
    """复算段 3b 一致性闸 + 段 5 eOhsStep 的推进/归一/边界 + 段 6 钳位。
    返回 (轨迹, 是否到达 bDone, 是否锁存故障, 步数)"""
    fault = False
    ring = False
    if nWidth < 1 or nWidth > 16 or not (0 <= nStartBit <= nWidth - 1) \
            or not (0 <= nEndBit <= nWidth - 1):
        fault = True
    if nStartBit == nEndBit:
        fault = True
    if (bDirUp and nStartBit > nEndBit) or ((not bDirUp) and nStartBit < nEndBit):
        if bWrap:
            ring = True
        else:
            fault = True
    if fault:
        return [], False, True, 0
    idx, step, done, trace = nStartBit, 0, False, [nStartBit]
    for _ in range(max_ticks):
        # eOhsStep
        idx = idx + (1 if bDirUp else -1)
        if ring and nWidth >= 1:
            # ST 的 MOD 与被除数为负时的行为同 C（截断），故原生 -1 MOD 16 = -0
            idx = int(math.fmod(idx, nWidth))
            if idx < 0:
                idx += nWidth
        if (bDirUp and idx > nEndBit) or ((not bDirUp) and idx < nEndBit):
            if bWrap:
                idx = nStartBit
            else:
                idx = nEndBit
                done = True
                trace.append(idx)
                break
        else:
            step += 1
        trace.append(idx)
    # 段 6：越宽钳位
    if idx > nWidth - 1:
        idx = nWidth - 1
        fault = True
    return trace, done, fault, step


def report():
    print("=" * 78)
    print("A) FC_DL_MsaLinearityCalc —— 正常量级是否仍算对（回归误判闸检查）")
    print("=" * 78)
    cases = [
        ("头部例值 参考10..50/偏倚0.1..0.5", [10, 20, 30, 40, 50],
         [0.1, 0.2, 0.3, 0.4, 0.5], 5, 0.01),
        ("SLOPE≈2：x=1..5, y=2x+1", [1, 2, 3, 4, 5], [3, 5, 7, 9, 11], 5, 2.0),
        ("SLOPE=-2：x=1..5, y=-2x+10", [1, 2, 3, 4, 5], [8, 6, 4, 2, 0], 5, -2.0),
        ("极小量级 1e-6 级偏倚", [1, 2, 3, 4], [1e-6, 2e-6, 3e-6, 4e-6], 4, 1e-6),
        ("大但有限 1e19 级参考值", [1e19, 2e19, 3e19], [1.0, 2.0, 3.0], 3, None),
        ("★溢出投毒 |ref|>1.84e19", [2e19, -2e19, 3e19], [1.0, 2.0, 3.0], 3, None),
        ("★Inf 入参", [INF, 2.0, 3.0], [1.0, 2.0, 3.0], 3, None),
        ("★NaN 入参", [float("nan"), 2.0, 3.0], [1.0, 2.0, 3.0], 3, None),
        ("★全同参考值（Sxx=0）", [5, 5, 5], [1, 2, 3], 3, None),
        ("★超大偏倚 3.4e38", [1, 2, 3], [3.4e38, -3.4e38, 3.4e38], 3, None),
    ]
    for nm, xr, yr, n, exp in cases:
        af = [f32(v) for v in xr]
        bf = [f32(v) for v in yr]
        ret, fi, fp, ok, bad, ec = msa_linearity(af, bf, n)
        verdict = "非有限直穿!" if (nan(ret) or nan(fi) or nan(fp)
                                  or abs(ret) == INF or abs(fi) == INF
                                  or abs(fp) == INF) else "无NaN/Inf"
        ok_s = ("期望斜率 %.6g" % exp) if exp is not None else ""
        print("  %-26s ret=%-14s bOk=%-5s bBad=%-5s eErr=%-9s %s %s"
              % (nm, ("%.6g" % ret) if not nan(ret) else "NaN", ok, bad, ec, verdict, ok_s))

    print()
    print("=" * 78)
    print("B) FC_DL_BissFrameTimeCalc —— 频率区间闸 + 四时间出口")
    print("=" * 78)
    print("  合法 BiSS 时钟域 100 kHz ~ 10 MHz 是否全含于闸 [1e3, 1e9]：")
    for hz in (100e3, 200e3, 500e3, 1e6, 2.5e6, 5e6, 10e6):
        o = biss_frame_time(hz, 40, 1.5)
        print("    %-10s → bOk=%-5s eErr=%-4s fFrameUs=%-9.4f fTimeUs=%-9.4f tFrame=%d ms"
              % ("%g Hz" % hz, o["bOk"], o["eErr"], o["fFrameUs"], o["fTimeUs"], o["tFrame"]))
    print("  越域/投毒边界：")
    for hz, nb, rt in [(0.0, 40, 1.5), (999.0, 40, 1.5), (1e3, 40, 1.5), (1e9, 40, 1.5),
                       (1.0001e9, 40, 1.5), (1e-32, 40, 1.5), (1e-31, 40, 1.5),
                       (1e6, 0, 1.5), (1e6, 4097, 1.5), (1e6, 40, 0.0), (1e6, 40, 3e38),
                       (INF, 40, 1.5), (float("nan"), 40, 1.5), (1e6, 40, INF)]:
        o = biss_frame_time(hz, nb, rt)
        bad = any((isinstance(v, float) and (nan(v) or abs(v) == INF))
                  for v in (o["ret"], o["fFrameUs"], o["fTimeUs"]))
        print("    fClock=%-9s nBit=%-5s ratio=%-8s → bOk=%-5s bBad=%-5s eErr=%-9s "
              "非有限直穿=%s" % ("%g" % hz, nb, "%g" % rt, o["bOk"], o["bBad"],
                                o["eErr"], "★是" if bad else "否"))

    print()
    print("=" * 78)
    print("C) FC_DL_ImpedanceReversalGuardCalc —— 正常组态是否误跳闸")
    print("=" * 78)
    print("  正常组态 fRevThr=2.0 / dt=0.001：")
    for nm, args in [
        ("稳态无翻转 F:5→5, slopePrev=0", (5.0, 5.0, 0.0, 0.001, 2.0, 3)),
        ("有翻转但幅值不足 1N<2N", (8.0, 8.5, 600.0, 0.001, 2.0, 3)),
        ("真反冲 F:8→5 slopePrev=+600", (5.0, 8.0, 600.0, 0.001, 2.0, 3)),
        ("无翻转纯下降 slopePrev<0", (5.0, 8.0, -600.0, 0.001, 2.0, 3)),
    ]:
        o = reversal_guard(*args)
        print("    %-30s bTrip=%-5s bBad=%-5s eErr=%-11s nTripCnt=%d"
              % (nm, o["bTrip"], o["bBad"], o["eErr"], o["nTripCnt"]))
    print("  异常阈值域（是否会误跳闸）：")
    for nm, thr in [("fRevThr=0.0（组态漏填）", 0.0), ("fRevThr=-1.0", -1.0),
                    ("fRevThr=NaN", float("nan")), ("fRevThr=+Inf", INF),
                    ("fRevThr=2.0（正常）", 2.0)]:
        o = reversal_guard(5.0, 8.0, 600.0, 0.001, thr, 3)
        print("    %-24s bTrip=%-5s bBad=%-5s eErr=%-11s nTripCnt=%d"
              % (nm, o["bTrip"], o["bBad"], o["eErr"], o["nTripCnt"]))

    print()
    print("=" * 78)
    print("D) FC_DL_BinaryToThermometerWord —— 四边界输入实际掩码")
    print("=" * 78)
    INT_MAX = 32767
    for nWidth in (8, 16):
        print("  nWidth=%d：" % nWidth)
        for nm, nIdx in [("nIdx=0", 0), ("nIdx=nWidth-1 = %d" % (nWidth - 1), nWidth - 1),
                         ("nIdx=nWidth   = %d" % nWidth, nWidth),
                         ("nIdx=INT_MAX  = %d" % INT_MAX, INT_MAX)]:
            o = binary_to_thermometer(nIdx, nWidth, False)
            m = binary_to_thermometer(nIdx, nWidth, True)
            print("    %-22s 低位起=16#%04X (nOnBits=%2d bSat=%-5s eErr=%-5s) 高位起=16#%04X"
                  % (nm, o["ret"], o["nOnBits"], o["bSat"], o["eErr"], m["ret"]))
    print("  反向/负数：")
    for nm, nIdx, nW in [("nIdx=-1", -1, 8), ("nWidth=0", 0, 0), ("nWidth=17", 0, 17)]:
        o = binary_to_thermometer(nIdx, nW, False)
        print("    %-12s → 16#%04X bOk=%-5s bBad=%-5s eErr=%s"
              % (nm, o["ret"], o["bOk"], o["bBad"], o["eErr"]))

    print()
    print("=" * 78)
    print("E) FB_DL_OneHotSelectorSeq —— 合法降序是否误杀 + MOD 归一后能否达 bDone")
    print("=" * 78)
    for nm, args in [
        ("升序 0→7 回绕 bDirUp=TRUE", (0, 7, 16, True, True)),
        ("降序 7→0 回绕 bDirUp=FALSE", (7, 0, 16, True, False)),
        ("升序 0→7 饱和（应达 bDone）", (0, 7, 16, False, True)),
        ("降序 7→0 饱和（应达 bDone）", (7, 0, 16, False, False)),
        ("跨零环 7→3 回绕 bDirUp=TRUE", (7, 3, 16, True, True)),
        ("跨零环 3→7 回绕 bDirUp=FALSE", (3, 7, 16, True, False)),
        ("★不一致 7→0 升序+饱和（应判故障）", (7, 0, 16, False, True)),
        ("★不一致 0→7 降序+饱和（应判故障）", (0, 7, 16, False, False)),
        ("宽度边界 0→15 nWidth=16", (0, 15, 16, True, True)),
    ]:
        tr, done, fault, step = onehot_scan(*args)
        print("    %-34s 到达bDone=%-5s 锁存故障=%-5s 步数=%-3d 轨迹前12=%s"
              % (nm, done, fault, step, tr[:12]))

    print()
    print("=" * 78)
    print("F) #10/#20 加 AND bEnable 后正常超时是否仍触发（条件等价性）")
    print("=" * 78)
    for bEn, q in [(True, True), (True, False), (False, True), (False, False)]:
        legacy = q
        new = q and bEn
        print("    bEnable=%-5s tonPhase.Q=%-5s → 旧判据=%-5s 新判据(AND bEnable)=%-5s %s"
              % (bEn, q, legacy, new,
                 "正常超时保留" if (bEn and q == new) else
                 ("撤使能被屏蔽（修好）" if not bEn else "")))


if __name__ == "__main__":
    report()
