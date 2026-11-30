# -*- coding: utf-8 -*-
"""R91 返修复裁：原缺陷可达性数值复现（修复前 vs 修复后）。
语义模型严格照抄两件 ST 的语句顺序；REAL 以 IEEE-754 双精度近似（NaN/Inf 语义同）。"""
import math

NAN = float('nan')
INF = float('inf')
EPS = 1e-9; BIG = 1e12; CDEF = 0.1; CMIN = 0.001; CMAX = 10.0
SECMIN = 60.0; RATEHI = 10.0; SPAN = 300.0; PCT = 100.0


def LIMIT_iec(mn, x, mx):          # IEC 典型：ELSE 支原样透传
    if x < mn:
        return mn
    if x > mx:
        return mx
    return x


def LIMIT_minmax(mn, x, mx):       # 另一种常见实现：MAX(MN, MIN(IN, MX))
    if math.isnan(x):
        return mx if not (x < mx) else x
    return max(mn, min(x, mx))


# ---------------- FB_DL_LyoShelfTempRampCtrl ----------------
def lyo_core(fActualC, fTargetC, fUp, fDn, fCyc, fBand, fOvl, state, sp, spInit, fault, xEn, xFault):
    cycBad = (not (fCyc > -BIG and fCyc < BIG)) or (fCyc < CMIN) or (fCyc > CMAX)
    uC = CDEF if cycBad else fCyc
    finOk = all(v > -BIG and v < BIG for v in (fTargetC, fActualC, fUp, fDn, fBand, fOvl))
    rateOk = (fUp > EPS and fUp <= RATEHI and fDn > EPS and fDn <= RATEHI
              and fBand > EPS and fOvl > EPS
              and abs(fTargetC) <= SPAN and abs(fActualC) <= SPAN)
    tonQ = False                                     # 本拍无去抖输出，保守取假
    if xFault and not fault:
        fault = True
    if (not finOk) and not fault:                    # 段5：0213
        fault = True
    if (not rateOk) and finOk and not fault:         # 段5：0214
        fault = True
    if tonQ and not fault:
        fault = True
    if (not spInit) and finOk:                       # 段6
        sp = fActualC
        spInit = True
    if state == 'Idle':                              # 段7
        state = 'Heat' if (fTargetC - sp) > fBand else ('Cool' if (sp - fTargetC) > fBand else 'Hold')
    elif state == 'Heat':
        if (not xEn) or fault:
            state = 'Idle'
        else:
            sp = sp + fUp / SECMIN * uC
            if sp >= fTargetC:
                sp = fTargetC; state = 'Hold'
    elif state == 'Cool':
        if (not xEn) or fault:
            state = 'Idle'
        else:
            sp = sp - fDn / SECMIN * uC
            if sp <= fTargetC:
                sp = fTargetC; state = 'Hold'
    elif state == 'Hold':
        if (not xEn) or fault:
            state = 'Idle'
        elif (fTargetC - sp) > fBand:
            state = 'Heat'
        elif (sp - fTargetC) > fBand:
            state = 'Cool'
        else:
            sp = fTargetC
    if not (sp > -BIG and sp < BIG):                 # 段8 一次闸（回退源=实测）
        sp = fActualC
    return sp, fault, state, fActualC


def lyo(a, post):
    sp, fault, st, act = lyo_core(**a)
    if post:
        if not (sp > -SPAN and sp < SPAN):           # 段8.5 ①  非有限 → 0 degC
            sp = 0.0
        if abs(sp) > SPAN:                           # 段8.5 ②
            sp = LIMIT_iec(-SPAN, sp, SPAN)
    return sp if not fault else sp, fault, st


def lyo_pre(**kw):
    a = dict(fTargetC=40.0, fUp=2.0, fDn=1.0, fCyc=0.1, fBand=0.5, fOvl=1.0,
             state='Heat', sp=30.0, spInit=True, fault=False, xEn=True, xFault=False)
    a.update(kw)
    act = a['fActualC']
    sp, fault, st = lyo(a, post=False)
    out = sp if not fault else act                    # 修复前段9故障侧 := fActualC
    return out, fault, st


def lyo_post(**kw):
    a = dict(fTargetC=40.0, fUp=2.0, fDn=1.0, fCyc=0.1, fBand=0.5, fOvl=1.0,
             state='Heat', sp=30.0, spInit=True, fault=False, xEn=True, xFault=False)
    a.update(kw)
    sp, fault, st = lyo(a, post=True)
    return sp if not fault else sp, fault, st       # 修复后故障侧 := _fSpC


# ---------------- FB_DL_JiggerBatchRecipeSeq ----------------
def jig_core(fTempC, hT, cT, band, pct, lvl, cyc, state, fault, LIMIT):
    finOk = all(v > -BIG and v < BIG for v in (fTempC, lvl, pct, hT, cT, band, cyc))
    cfgOk = (band > EPS and pct > 0.0 and pct <= PCT and lvl >= 0.0 and lvl <= PCT
             and hT > cT and abs(hT) <= SPAN and abs(cT) <= SPAN and abs(fTempC) <= SPAN
             and cyc >= CMIN and cyc <= CMAX)
    if (not finOk) or (not cfgOk):
        if not fault:
            fault = True
        state = 'Fault'
    sp = fTempC                                       # 段6：待机/故障相均置实测
    if not (sp > -BIG and sp < BIG):                  # 段7 一次回退
        sp = fTempC
    sp = LIMIT(-SPAN, sp, SPAN)                       # 段7 LIMIT
    return sp, fault, state, fTempC


def jig(a, post, LIMIT=LIMIT_iec):
    sp, fault, st, act = jig_core(**a, LIMIT=LIMIT)
    if post and not (sp > -SPAN and sp < SPAN):       # 段7.5
        sp = 0.0
    out = sp if not fault else (act if not post else sp)
    return out, fault, st


def jig_pre(**kw):
    a = dict(fTempC=60.0, hT=90.0, cT=60.0, band=2.0, pct=80.0, lvl=60.0, cyc=0.2,
             state='Idle', fault=False)
    a.update(kw)
    return jig(a, post=False, LIMIT=kw.pop('_L', LIMIT_iec) if False else LIMIT_iec)


def jig_post(**kw):
    a = dict(fTempC=60.0, hT=90.0, cT=60.0, band=2.0, pct=80.0, lvl=60.0, cyc=0.2,
             state='Idle', fault=False)
    a.update(kw)
    return jig(a, post=True)


def fmt(v):
    if isinstance(v, float):
        if math.isnan(v):
            return "NaN"
        if math.isinf(v):
            return "+Inf" if v > 0 else "-Inf"
        return "%.6g" % v
    return str(v)


def good(v):
    return isinstance(v, float) and math.isfinite(v) and abs(v) <= SPAN


rows = [
    ("Lyo 正常：实测25 目标40 SP=30 Heat", lyo_pre(fActualC=25.0), lyo_post(fActualC=25.0)),
    ("Lyo 实测=NaN（传感器坏帧/未初始化）", lyo_pre(fActualC=NAN), lyo_post(fActualC=NAN)),
    ("Lyo 实测=+Inf（浮点溢出）", lyo_pre(fActualC=INF), lyo_post(fActualC=INF)),
    ("Lyo 实测=1e30（超量级有限值）", lyo_pre(fActualC=1e30), lyo_post(fActualC=1e30)),
    ("Lyo 实测=NaN 且 _fSpC 亦非有限", lyo_pre(fActualC=NAN, sp=NAN), lyo_post(fActualC=NAN, sp=NAN)),
    ("Lyo 边界：目标=300.0 恰好，Hold SP=300", lyo_pre(fActualC=299.0, fTargetC=300.0, state='Hold', sp=300.0),
     lyo_post(fActualC=299.0, fTargetC=300.0, state='Hold', sp=300.0)),
    ("Jig 正常：实测60 升90 降60 Idle", jig_pre(fTempC=60.0), jig_post(fTempC=60.0)),
    ("Jig 实测=NaN", jig_pre(fTempC=NAN), jig_post(fTempC=NAN)),
    ("Jig 实测=+Inf", jig_pre(fTempC=INF), jig_post(fTempC=INF)),
    ("Jig 实测=1e30", jig_pre(fTempC=1e30), jig_post(fTempC=1e30)),
    ("Jig 边界：实测=300.0 恰等于跨度", jig_pre(fTempC=300.0), jig_post(fTempC=300.0)),
]

print("%-46s %-10s %-10s %s" % ("用例", "修复前出口", "修复后出口", "说明"))
print("-" * 118)
for name, a, b in rows:
    tag = "OK" if good(b[0]) else "★仍非有限/越域"
    print("%-46s %-10s %-10s 前:%s 后:%s %s" % (
        name, fmt(a[0]), fmt(b[0]),
        ("非有限→缺陷" if not good(a[0]) else "有限"),
        ("有限" if good(b[0]) else "非有限→缺陷"), tag))

print()
print("[LIMIT 对 NaN 的两种实现口径 → 修复前 Jig 结论是否改变]")
for nm, L in (("ELSE 透传（IEC 典型）", LIMIT_iec), ("MAX(MN,MIN(IN,MX))", LIMIT_minmax)):
    a = dict(fTempC=NAN, hT=90.0, cT=60.0, band=2.0, pct=80.0, lvl=60.0, cyc=0.2,
             state='Idle', fault=False)
    sp, fault, st, _act = jig_core(LIMIT=L, **a)
    out = a['fTempC']                                # 修复前故障侧 := fTempC
    print("  %-22s 段7 _fSpC=%-6s 故障侧出口=%s" % (nm, fmt(sp), fmt(out)))
