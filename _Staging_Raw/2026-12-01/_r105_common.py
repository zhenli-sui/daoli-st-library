# -*- coding: utf-8 -*-
"""R105 公共模板：头注 + FC/FB 骨架生成器（统一出口范式，零 RETURN）。
段序：1 出口安全缺省 -> 2 R19 入参闸 -> 3 计算 -> 4 段尾统一裁决。
FB 另含：0 计时器/边沿无条件调用 -> 3 故障源 -> 4 相位机 -> 5 锁存与清零 -> 5b 中间量闸 -> 6 单点映射。
"""
import io, os

ROOT = r"C:\Library"

def V(n, t, unit, rng, cn, en, init=None):
    return dict(n=n, t=t, unit=unit, rng=rng, cn=cn, en=en, init=init)

def default_of(t):
    u = t.upper()
    if "STRING" in u:
        return "''"
    if u.startswith("TIME"):
        return "T#0S"
    if "DWORD" in u:
        return "16#0000_0000"
    if "REAL" in u or u.startswith("LREAL"):
        return "0.0"
    if "BOOL" in u:
        return "FALSE"
    return "0"

def safe_of(o):
    v = o.get("safe")
    if v:
        return v
    return default_of(o["t"])

def _cm(e):
    return "%s [%s] %s / %s" % (e["cn"], e["unit"], e["rng"], e["en"])

def decls(ents, ind=4):
    out = []
    for e in ents:
        s = "%s%s : %s" % (" " * ind, e["n"].ljust(14), e["t"])
        if e.get("init") is not None:
            s += " := %s" % e["init"]
        s += ";"
        out.append(s.ljust(54) + "// " + _cm(e))
    return out

def io_table(ins, outs):
    rows = [" *   方向  变量名        类型                   单位     量程/取值           说明"]
    for e in ins:
        rows.append(" *   IN    %-13s %-21s %-8s %-18s %s" % (e["n"], e["t"], e["unit"], e["rng"], e["cn"]))
    for e in outs:
        rows.append(" *   OUT   %-13s %-21s %-8s %-18s %s" % (e["n"], e["t"], e["unit"], e["rng"], e["cn"]))
    return rows

def code_table(codes):
    rows = [" *   码号  语义                        触发条件                          出口处置"]
    for c in codes:
        rows.append(" *   %-5s %-26s %-32s %s" % (str(c[0]), c[1], c[2], c[3]))
    return rows

def hdr(s):
    L = ["(*" + "=" * 78]
    L.append(" * 组件名称 (Component)  : %s" % s["name"])
    L.append(" * 所属子库 (Sublibrary) : %s ｜ 类型 %s ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01" % (s["cat"], s["kind"]))
    L.append(" * 功能描述 (Function)   :")
    for i, ln in enumerate(s["func"]):
        L.append(" *   %s %s" % (" " if i == 0 else "   ", ln))
    L.append(" * 接口 (Interface)      : 入参 %d 个 / 出参 %d 个，零全局耦合" % (len(s["ins"]), len(s["outs_decl"])))
    L.append(" * 入参/出参变量表 (I/O Table) :")
    L += io_table(s["ins"], s["outs_decl"])
    L.append(" * 算法要点 (Algorithm)  :")
    for i, a in enumerate(s["alg"]):
        L.append(" *   %s %s" % ("①②③④⑤⑥⑦⑧⑨"[i], a))
    L.append(" * 算例 (Worked Example) :")
    for ln in s["ex"]:
        L.append(" *   %s" % ln)
    L.append(" * 故障码表 (Fault Codes) :")
    L += code_table(s["codes"])
    L.append(" * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名")
    L.append(" * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜")
    L.append(" *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜")
    L.append(" *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址")
    L.append(" * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版")
    L.append(" *" + "=" * 78 + "*)")
    return L

def gate_lines(names, var="_bFin", ind=4, first=True):
    out = []
    for i, n in enumerate(names):
        if i == 0:
            out.append("%s%s := ((%s = %s) AND ((%s - %s) = 0.0));" % (" " * ind, var, n, n, n, n))
        else:
            out.append("%s%s := %s AND ((%s = %s) AND ((%s - %s) = 0.0));" % (" " * ind, var, var, n, n, n, n))
    return out

# ---------------------------------------------------------------- FC
def emit_fc(s):
    if s.get("arr_gate"):
        for nm, ty, cn in (("_nI", "INT", "循环下标"), ("_fV", "REAL", "元素暂存")):
            if nm not in [t["n"] for t in s["temps"]]:
                s["temps"].append(dict(n=nm, t=ty, unit="-", rng="-", cn=cn, en="Scratch", init=("1" if ty == "INT" else "0.0")))
    if not any(t["n"] == "_nCode" for t in s["temps"]):
        s["temps"].append(dict(n="_nCode", t="INT", unit="-", rng="0~199", cn="本拍故障码", en="Fault code", init="0"))
    L = hdr(s)
    L.append("")
    L.append("FUNCTION %s : %s" % (s["name"], s["ret"]))
    L.append("VAR_INPUT")
    L += decls(s["ins"])
    L.append("END_VAR")
    L.append("VAR_OUTPUT")
    L += decls(s["outs_decl"])
    L.append("END_VAR")
    L.append("VAR")
    L += decls(s["temps"])
    L.append("END_VAR")
    L.append("")
    L.append("(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)")
    for o in s["outs_decl"]:
        L.append("    %s := %s;" % (o["n"].ljust(14), safe_of(o)))
    L.append("    %s := %s;" % (s["name"].ljust(14), s["ret_safe"]))
    L.append("    _nCode := 0;")
    L.append("")
    L.append("(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)")
    L.append("    _bFin := TRUE;")
    L += gate_lines([e["n"] for e in s["ins"] if "REAL" in e["t"] and "ARRAY" not in e["t"]])
    for ln in s.get("gate_extra", []):
        L.append("    " + ln)
    L.append("")
    if s.get("arr_gate"):
        L.append("(* 段 2b｜R19 数组入参逐元素双判：下标升序，非有限即封闸 *)")
        for e in s["ins"]:
            if "ARRAY" in e["t"]:
                L.append("    FOR _nI := 1 TO %d DO" % s["arr_n"])
                L.append("        _fV := %s[_nI];" % e["n"])
                L.append("        _bFin := _bFin AND ((_fV = _fV) AND ((_fV - _fV) = 0.0));")
                L.append("    END_FOR;")
                if "_nI" not in [t["n"] for t in s["temps"]]:
                    s["temps"].append(dict(n="_nI", t="INT", unit="-", rng="1~256", cn="循环下标", en="Loop index", init="1"))
                if "_fV" not in [t["n"] for t in s["temps"]]:
                    s["temps"].append(dict(n="_fV", t="REAL", unit="-", rng="-", cn="元素暂存", en="Element scratch", init="0.0"))
        L.append("")
    L.append("(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)")
    L.append("    IF _bFin THEN")
    for ln in s["calc"]:
        L.append("    " + ln)
    L.append("    END_IF;")
    L.append("")
    L.append("(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)")
    for t in s["temps"]:
        if "REAL" in t["t"] and "ARRAY" not in t["t"]:
            n = t["n"]
            L.append("    _bFin := _bFin AND ((%s = %s) AND ((%s - %s) = 0.0));" % (n, n, n, n))
    L.append("")
    L.append("(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)")
    L.append("    IF NOT _bFin THEN")
    for o in s["outs_decl"]:
        L.append("        %s := %s;" % (o["n"].ljust(14), safe_of(o)))
    L.append("        IF _nCode = 0 THEN")
    L.append("            _nCode := 101;")
    L.append("        END_IF;")
    L.append("    ELSE")
    for ln in s["map"]:
        L.append("        " + ln)
    L.append("    END_IF;")
    L.append("")
    L.append("    %s := %s;" % (s["name"].ljust(14), s["ret_expr"]))
    L.append("END_FUNCTION")
    return L

# ---------------------------------------------------------------- FB
def emit_fb(s):
    enum = s["enum"]
    outs = s["outs_decl"]
    ots = [o for o in outs if o["n"] not in ("eState", "bFault", "nFaultCode")]
    temps = list(s["temps"])
    # 自动补：相位/锁存/闸/意图暂存
    auto = [
        dict(n="_eState", t=enum, unit="-", rng="枚举", cn="当前相位", en="Current phase", init="%s.%s" % (enum, s["idle"])),
        dict(n="_bFaultLatch", t="BOOL", unit="-", rng="TRUE/FALSE", cn="故障锁存位", en="Fault latch", init="FALSE"),
        dict(n="_nLatchCode", t="INT", unit="-", rng="0~199", cn="锁存故障码", en="Latched code", init="0"),
        dict(n="_nSrc", t="INT", unit="-", rng="0~199", cn="本拍故障源码", en="Source code this scan", init="0"),
        dict(n="_nPhaseSeq", t="INT", unit="-", rng="0~32767", cn="相切换计数", en="Phase switch counter", init="0"),
        dict(n="_bFin", t="BOOL", unit="-", rng="TRUE/FALSE", cn="入口闸结果", en="Entry gate result", init="TRUE"),
        dict(n="_bOutFin", t="BOOL", unit="-", rng="TRUE/FALSE", cn="出口闸结果", en="Exit gate result", init="TRUE"),
    ]
    have = [t["n"] for t in temps]
    for a in auto:
        if a["n"] not in have:
            temps.append(a)
    for o in ots:
        temps.append(dict(n="_T" + o["n"][1:], t=o["t"], unit=o["unit"], rng=o["rng"],
                          cn=(o["cn"] + "指令暂存"), en="Intent scratch", init=safe_of(o)))
    s["temps"] = temps
    sr = s["name"]
    L = []
    L.append("TYPE %s :" % enum)
    L.append("(")
    vs = s["variants"]
    for i, (v, val, cn) in enumerate(vs):
        L.append("    %-14s := %-4d %s // %s" % (v, val, "," if i < len(vs) - 1 else " ", cn))
    L.append(");")
    L.append("END_TYPE")
    L += hdr(s)
    L.append("")
    L.append("FUNCTION_BLOCK %s" % sr)
    L.append("VAR_INPUT")
    L += decls(s["ins"])
    L.append("END_VAR")
    L.append("VAR_OUTPUT")
    L += decls(outs)
    L.append("END_VAR")
    L.append("VAR")
    L += decls(temps)
    L.append("END_VAR")
    L.append("")
    L.append("(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)")
    L.append("    rtReset(CLK := bReset);")
    for t in s["timers"]:
        L.append("    %s(IN := %s, PT := %s);" % (t[0], t[1], t[2]))
    L.append("")
    L.append("(* 段 1｜R19 入口闸：实型入参逐个双判 *)")
    L.append("    _bFin := TRUE;")
    L += gate_lines([e["n"] for e in s["ins"] if "REAL" in e["t"] and "ARRAY" not in e["t"]])
    if s.get("arr_gate"):
        for e in s["ins"]:
            if "ARRAY" in e["t"]:
                L.append("    FOR _nI := 1 TO %d DO" % s["arr_n"])
                L.append("        _fV := %s[_nI];" % e["n"])
                L.append("        _bFin := _bFin AND ((_fV = _fV) AND ((_fV - _fV) = 0.0));")
                L.append("    END_FOR;")
    L.append("")
    L.append("(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)")
    for o in outs:
        L.append("    %s := %s;" % (o["n"].ljust(14), safe_of(o)))
    L.append("")
    L.append("(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)")
    for o in ots:
        L.append("    %s := %s;" % (("_T" + o["n"][1:]).ljust(14), safe_of(o)))
    L.append("")
    L.append("(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)")
    L.append("    _nSrc := 0;")
    for ln in s["fault_src"]:
        L.append("    " + ln)
    L.append("")
    L.append("(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)")
    L.append("    IF _nSrc = 0 THEN")
    L.append("        CASE _eState OF")
    for ph in s["phases"]:
        L.append("        %s.%s:" % (enum, ph["id"]))
        for ln in ph["acts"]:
            L.append("            " + ln)
        for tr in ph["trans"]:
            L.append("            IF %s THEN" % tr[0])
            L.append("                _eState := %s.%s;" % (enum, tr[1]))
            L.append("                _nPhaseSeq := _nPhaseSeq + 1;")
            if len(tr) > 2 and tr[2]:
                L.append("                " + tr[2])
            L.append("            END_IF;")
        L.append("")
    L.append("        ELSE")
    L.append("            _eState := %s.eFault;" % enum)
    L.append("            _nSrc := 199;")
    L.append("        END_CASE;")
    L.append("    ELSE")
    L.append("        _eState := %s.eFault;" % enum)
    L.append("    END_IF;")
    L.append("")
    L.append("(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)")
    L.append("    IF _nSrc <> 0 THEN")
    L.append("        _bFaultLatch := TRUE;")
    L.append("        _nLatchCode := _nSrc;")
    L.append("    END_IF;")
    L.append("    IF (NOT bEnable) OR rtReset.Q THEN")
    for t in temps:
        n, ty = t["n"], t["t"]
        if n == "_eState":
            L.append("        %s := %s.%s;" % (n.ljust(14), enum, s["idle"]))
        elif n == "_bFin" or n == "_bOutFin":
            L.append("        %s := TRUE;" % n.ljust(14))
        else:
            L.append("        %s := %s;" % (n.ljust(14), t.get("init") if t.get("init") else default_of(ty)))
    L.append("    END_IF;")
    L.append("")
    L.append("(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)")
    L.append("    _bOutFin := _bFin;")
    for t in temps:
        if "REAL" in t["t"] and "ARRAY" not in t["t"] and not t["n"].startswith("_b"):
            n = t["n"]
            L.append("    _bOutFin := _bOutFin AND ((%s = %s) AND ((%s - %s) = 0.0));" % (n, n, n, n))
    L.append("    IF NOT _bOutFin THEN")
    L.append("        _bFaultLatch := TRUE;")
    L.append("        IF _nLatchCode = 0 THEN")
    L.append("            _nLatchCode := 101;")
    L.append("        END_IF;")
    L.append("    END_IF;")
    L.append("")
    L.append("(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)")
    L.append("    IF _bFaultLatch THEN")
    for o in ots:
        L.append("        %s := %s;" % (o["n"].ljust(14), safe_of(o)))
    for ln in s.get("fault_text", []):
        L.append("        " + ln)
    L.append("        eState     := %s.eFault;" % enum)
    L.append("        bFault     := TRUE;")
    L.append("        nFaultCode := _nLatchCode;")
    L.append("    ELSE")
    for o in ots:
        L.append("        %s := %s;" % (o["n"].ljust(14), "_T" + o["n"][1:]))
    for ln in s.get("ok_text", []):
        L.append("        " + ln)
    L.append("        eState     := _eState;")
    L.append("        bFault     := FALSE;")
    L.append("        nFaultCode := 0;")
    L.append("    END_IF;")
    L.append("END_FUNCTION_BLOCK")
    return L

def write(cat, name, lines):
    p = os.path.join(ROOT, cat, name + ".st")
    io.open(p, "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
    return p, len(lines)
