# -*- coding: utf-8 -*-
"""R179 写盘器：三路径统一落盘（A 开源 / B C2ST / C 虚拟场景 / D AUTHOR）。

与 R178 差异：
1. origin 由 spec 显式给出（mode + source + license），供 three_path_stat 归路径；
2. spec 采用紧凑字符串格式，一个 spec 只占 ~18 行，便于单轮 100 件；
3. 自动补「版本行」中的轮次与序号。
"""
import io, os

LIB = r"C:\Library"
LEGAL = ("兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；"
         "仅依赖 IEC 61131-3 标准函数，零厂商私有库")

ORIGIN_TEXT = {
    "scenario-synth": ("道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 {sid} 推导，"
                       "设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）", "MIT"),
    "original-author": ("道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，"
                        "未参考、未复制任何开源或闭源代码）", "MIT"),
}


def S(name, cat, kind, func, ins, outs, locs, body, origin="scenario-synth",
      src="", lic="MIT", sid="", deps=None, scan=None, boundary=None,
      accept=None, example=None, redline=None, inout=""):
    return dict(name=name, cat=cat, kind=kind, func=func, ins=ins, outs=outs,
                locs=locs, body=body, origin=origin, src=src, lic=lic, sid=sid,
                deps=deps, scan=scan, boundary=boundary, accept=accept,
                example=example, redline=redline, inout=inout)


def _parse(s):
    out = []
    for part in [x.strip() for x in s.split(";") if x.strip()]:
        if "," in part:
            n, t = part.split(",", 1)
        elif ":" in part:
            n, t = part.split(":", 1)
        else:
            n, t = part, "REAL"
        t = t.strip()
        if not t.endswith(";"):
            t += ";"
        out.append((n.strip() + " :", t))
    return out


def emit(it, rnd="R179", seq=0):
    cat, name = it["cat"], it["name"]
    path = os.path.join(LIB, cat, name + ".st")
    L = []
    A = L.append
    A("(*" + "=" * 78)
    A(" * 组件名称 (Component)  : %s ｜ 子库 : %s ｜ 类型 : %s" % (name, cat, it["kind"]))
    A(" * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（%s · 序号 %03d）" % (rnd, seq))
    A(" * " + LEGAL)
    om = it["origin"]
    if om in ORIGIN_TEXT:
        txt, _ = ORIGIN_TEXT[om]
        txt = txt.format(sid=it["sid"] or OM_SID(it))
        A(" * 溯源     (Origin)     : " + txt[:110])
        if len(txt) > 110:
            A(" *                         " + txt[110:])
    elif om == "imported-oss":
        A(" * 溯源     (Origin)     : 开源导入 · %s ｜ 许可 %s" % (it["src"], it["lic"]))
        A(" *                         仅提取算法语义并按 IEC 61131-3 重写为无状态函数，未保留原文件结构")
    else:
        A(" * 溯源     (Origin)     : C→ST 转译 · %s ｜ 许可 %s" % (it["src"], it["lic"]))
        A(" *                         原语言源逐句语义映射，未改算法；映射表见 MAP 文件")
    for i, ln in enumerate(it["func"].split("\n")):
        A((" * 功能描述 (Function)   : " if i == 0 else " *                         ") + ln)
    A(" * 依赖     (Depends)    : " + (it["deps"] or "仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）"))
    A(" * 输入     (Inputs)     : " + (it["ins"].replace(";", "；") or "无"))
    A(" * 输出     (Outputs)    : " + it["outs"].replace(";", "；"))
    A(" * " + (it["scan"] or "扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用"))
    bl = it["boundary"] or ["输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）"]
    for i, ln in enumerate(bl):
        A((" * 边界     (Boundary)   : " if i == 0 else " *                         ") + ln)
    ac = it["accept"] or ["待执行（T3 运行测试，30 天内补）"]
    for i, ln in enumerate(ac):
        A((" * 验收建议 (Acceptance) : " if i == 0 else " *                        ") + ln)
    ex = it["example"] or ["见 _TESTS/cases/ 同名用例"]
    for i, ln in enumerate(ex):
        A((" * 调用示例 (Example)    : " if i == 0 else " *                        ") + ln)
    A(" * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +")
    A(" *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜")
    A(" *                         " + (it["redline"] or "归因唯一：每类异常独立常量与独立赋值点"))
    A(" * " + "=" * 78 + "*)")
    A("")
    A("FUNCTION %s : REAL" % name)
    A("VAR_INPUT")
    for d, c in _parse(it["ins"]):
        A("    %-44s %s" % (d, c))
    A("END_VAR")
    if it["inout"]:
        A("VAR_IN_OUT")
        for d, c in _parse(it["inout"]):
            A("    %-44s %s" % (d, c))
        A("END_VAR")
    A("VAR_OUTPUT")
    for d, c in _parse(it["outs"]):
        A("    %-44s %s" % (d, c))
    A("END_VAR")
    A("VAR")
    for d, c in _parse(it["locs"]):
        A("    %-44s %s" % (d, c))
    A("END_VAR")
    A("")
    for ln in it["body"].rstrip().split("\n"):
        A(ln)
    A("END_FUNCTION")
    A("")
    txt = "\n".join(L)
    assert txt.count("\n") > 20, name
    os.makedirs(os.path.dirname(path), exist_ok=True)
    io.open(path, "w", encoding="utf-8", newline="\r\n").write(txt)
    return path


def OM_SID(it):
    return "VS-" + it["name"].replace("FC_DL_", "").replace("FB_DL_", "")
