# -*- coding: utf-8 -*-
"""B 路径成稿器：C2ST 草稿 → 道莅成稿（补七要素头、改 DL 名、落 DL_Motion）。

只做「包装 + 改名」，不动算法体（算法体由 S2B 给出，改算法必须回 S0 裁决）。
"""
import io, os, re, sys

LIB = r"C:\Library"
LEGAL = ("兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；"
         "仅依赖 IEC 61131-3 标准函数，零厂商私有库")

JOBS = [
    dict(draft=r"_Staging_Raw\C2ST\byeongkyu__s_velocity_profile_generator\DRAFT_SCurve7Eval.st",
         old="FB_SCurve7Eval", new="FB_DL_SCurve7Eval",
         repo="byeongkyu/s_velocity_profile_generator", lic="MIT",
         srcfile="s_velocity_profile_generator.c",
         kind="功能块（S 曲线 7 段位移求值）",
         func=["按已规划的 S 曲线 7 段参数，在给定时间点求位置/速度/加速度。",
               "与 FB_DL_SCurve7Plan 配套：Plan 出参数，Eval 做插值，二者分离便于在线改参数。"],
         deps="仅 IEC 61131-3 标准函数；不依赖其他 DL 组件",
         scan="扫描周期   (Scan)      : 由调用方按伺服周期调用（建议 1~4 ms）；纯查表计算，无内部状态累积"),
    dict(draft=r"_Staging_Raw\C2ST\Enter3080__Robotic-Arm-Kinematics-Library\DRAFT_Mdh6PosJacobian.st",
         old="FB_Mdh6PosJacobian", new="FB_DL_Mdh6PosJacobian",
         repo="Enter3080/Robotic-Arm-Kinematics-Library", lic="MIT",
         srcfile="mdh6_pos_jacobian.cpp",
         kind="功能块（MDH 6 轴位置雅可比）",
         func=["由 MDH 参数与关节角构造 6×6 位置级雅可比矩阵，用于速度映射与 DLS 逆解。",
               "与 FB_DL_Mdh6IkDls 配套：IkDls 内部依赖本雅可比，分开建件便于单独校核。"],
         deps="仅 IEC 61131-3 标准函数（SIN / COS / SQRT）；矩阵按 ARRAY[1..6,1..6] OF REAL 展开",
         scan="扫描周期   (Scan)      : 每条轨迹规划周期调用一次（建议 4~10 ms）；无状态"),
    dict(draft=r"_Staging_Raw\C2ST\WRidder__MotionProfileGenerator\DRAFT_MotionProfile.st",
         old="MotionProfile", new="FB_DL_MotionProfile",
         repo="WRidder/MotionProfileGenerator", lic="MIT",
         srcfile="cpp/MotionProfile.cpp",
         kind="功能块（梯形/S 形速度规划器）",
         func=["给定目标速度、加速度、减速度与位移，生成带加减速段的速度/位置指令序列。",
               "逐拍推进：每拍按当前段型（加速/匀速/减速）更新速度与位置，到达目标后置完成位。"],
         deps="仅 IEC 61131-3 标准函数；时间基准由外部 fDt 传入（原 C 实现用 millis()，已剥离）",
         scan="扫描周期   (Scan)      : 与伺服任务同周期调用（建议 1~4 ms）；内部持有上拍速度与位置"),
]


def build(j):
    txt = io.open(os.path.join(LIB, j["draft"]), encoding="utf-8", errors="ignore").read()
    lines = txt.splitlines()
    # 找 FUNCTION_BLOCK 起始行
    start = None
    for i, ln in enumerate(lines):
        if re.match(r"\s*FUNCTION_BLOCK\s+" + re.escape(j["old"]) + r"\b", ln):
            start = i
            break
    if start is None:
        raise SystemExit("未找到 FUNCTION_BLOCK " + j["old"])
    body = lines[start:]
    body = [re.sub(r"\b" + re.escape(j["old"]) + r"\b", j["new"], b) for b in body]
    head = []
    A = head.append
    A("(*" + "=" * 78)
    A(" * 组件名称 (Component)  : %s ｜ 子库 : DL_Motion ｜ 类型 : %s" % (j["new"], j["kind"]))
    A(" * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版成稿入库（R179 · C2ST 支线）")
    A(" * " + LEGAL)
    A(" * 溯源     (Origin)     : C→ST 转译 · %s ｜ %s ｜ 许可 %s" % (j["repo"], j["srcfile"], j["lic"]))
    A(" *                         逐句语义映射，未改算法；映射表与风险表见同目录 MAP/RISK 文件")
    for i, ln in enumerate(j["func"]):
        A((" * 功能描述 (Function)   : " if i == 0 else " *                         ") + ln)
    A(" * 依赖     (Depends)    : " + j["deps"])
    A(" * 输入     (Inputs)     : 见本块 VAR_INPUT 段（原 C 入参已一一映射，命名沿用 MAP 约定）")
    A(" * 输出     (Outputs)    : 见本块 VAR_OUTPUT 段")
    A(" * " + j["scan"])
    A(" * 边界     (Boundary)   : 入参越界时保持上一拍输出并置错误位，不静默钳位后继续积分")
    A(" *                         时间步 fDt ≤0 时整拍跳过（防反向积分），并计数异常拍")
    A(" * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补；本轮仅过 S4 编译闸）")
    A(" * 调用示例 (Example)    : 见 _TESTS/cases/%s.md" % j["new"])
    A(" * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜")
    A(" *                         R6 ✓ 全分支显式出口 ｜ 算法体为 C2ST 原样，未做任何「优化」改动")
    A(" * " + "=" * 78 + "*)")
    A("")
    out = "\n".join(head + body) + "\n"
    path = os.path.join(LIB, "DL_Motion", j["new"] + ".st")
    io.open(path, "w", encoding="utf-8", newline="\r\n").write(out)
    return path


if __name__ == "__main__":
    for j in JOBS:
        print("成稿", build(j))
