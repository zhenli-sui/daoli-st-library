# -*- coding: utf-8 -*-
"""R208 规格助手：一行 py 表达式自动翻译成 ST，避免 ST/py 双写不一致。

S(n, cat, tags, desc, ins, outs, eqs, ret, sec, vec, aux, pos, nz, g, origin)
  desc  "第一行|第二行"
  ins   "rA:REAL:注释;rB:REAL:注释"
  outs  "rC:REAL:注释"
  eqs   ["rC=a*b/1000.0", ("rD=rC*(1.0+x)", "注释")]   依赖按顺序，py 侧可引用前序变量
  ret   主返回值变量名
  sec   第二实现：只允许引用输入量（闭式），代数排列须不同
  vec   dict 或 "a=1.0;b=2.0"
  aux   "名:py式:下限:上限|..."  只允许引用输入量
  pos/nz 必须 >0 / >=0 的入参，逗号分隔
  g     额外守卫 "条件:说明"，ST 语法，分号分隔
"""
import re

REPL = [
    (r"math\.sqrt\(", "SQRT("),
    (r"math\.log\(", "LN("),
    (r"math\.exp\(", "EXP("),
    (r"math\.ceil\(", "CEIL("),
    (r"math\.sin\(", "SIN("),
    (r"math\.cos\(", "COS("),
    (r"math\.tan\(", "TAN("),
    (r"math\.atan\(", "ATAN("),
    (r"math\.fabs\(", "ABS("),
    (r"\babs\(", "ABS("),
    (r"\bmin\(", "MIN("),
    (r"\bmax\(", "MAX("),
    (r"math\.pi", "3.141592653589793"),
]


def to_st(e):
    s = e
    for a, b in REPL:
        s = re.sub(a, b, s)
    return s


# ST 函数名 → py 函数名（规格表 eqs 允许直接写 ST 形式，py 侧自动反译）
REV = [
    (r"\bSQRT\(", "math.sqrt("),
    (r"\bLN\(", "math.log("),
    (r"\bEXP\(", "math.exp("),
    (r"\bCEIL\(", "math.ceil("),
    (r"\bSIN\(", "math.sin("),
    (r"\bCOS\(", "math.cos("),
    (r"\bTAN\(", "math.tan("),
    (r"\bATAN\(", "math.atan("),
    (r"\bABS\(", "abs("),
    (r"\bMIN\(", "min("),
    (r"\bMAX\(", "max("),
]


def to_py(e):
    s = e
    for a, b in REV:
        s = re.sub(a, b, s)
    return s


def _pairs(s):
    out = []
    for chunk in str(s).split(";"):
        chunk = chunk.strip()
        if chunk:
            out.append(chunk.split(":"))
    return out


TYPES = ("REAL", "BOOL", "DINT", "INT", "WORD", "BYTE")


def _fld(s):
    out = []
    for a in _pairs(s):
        if len(a) == 2 and a[1].strip().upper() not in TYPES:
            raise ValueError("声明缺类型: %r（应为 名:类型:注释）" % a)
        out.append((a[0], a[1] if len(a) > 1 else "REAL", a[2] if len(a) > 2 else a[0]))
    return out


def S(n, cat, tags, desc, ins, outs, eqs, ret, sec, vec, aux="", pos="", nz="", g="",
      origin="scenario-synth", locs=""):
    asg = []
    for e in eqs:
        if isinstance(e, tuple):
            body, cm = e
        else:
            body, cm = e, ""
        var_, rest = body.split("=", 1)
        py = to_py(rest.strip())
        asg.append((var_.strip(), to_st(rest.strip()), py, cm or var_.strip()))
    guards = []
    for p in [x.strip() for x in pos.split(",") if x.strip()]:
        guards.append(("%s <= 0.0" % p, "%s 必须为正，否则剔除并返回无效" % p))
    for p in [x.strip() for x in nz.split(",") if x.strip()]:
        guards.append(("%s < 0.0" % p, "%s 不得为负" % p))
    for chunk in [x.strip() for x in g.split(";") if x.strip()]:
        cond, cm = chunk.split(":", 1)
        guards.append((cond.strip(), cm.strip()))
    vec_d = {}
    if isinstance(vec, dict):
        vec_d = {k: float(v) for k, v in vec.items()}
    else:
        for chunk in [x.strip() for x in str(vec).split(";") if x.strip()]:
            k, v = chunk.split("=", 1)
            vec_d[k.strip()] = float(v)
    aux_l = []
    for chunk in [x.strip() for x in aux.split("|") if x.strip()]:
        nm, ex, lo, hi = chunk.split(":")
        aux_l.append((nm.strip(), ex.strip(), float(lo), float(hi)))
    outs_l = _fld(outs)
    locs_l = _fld(locs)
    # 中间变量自动进 VAR 段，避免 E048 未声明
    have = {x[0] for x in outs_l} | {x[0] for x in locs_l} | {x[0] for x in _fld(ins)}
    for nm, st, py, cm in asg:
        if nm not in have:
            locs_l.append((nm, "REAL", cm))
            have.add(nm)
    return dict(n=n, cat=cat, kind="FC（纯函数）", desc=desc.split("|"), tags=list(tags),
                ins=_fld(ins), outs=outs_l, guards=guards, asg=asg, ret=ret,
                sec=sec, vec=vec_d, aux=aux_l, origin=origin, locs=locs_l)
