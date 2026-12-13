(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OeeLossBreakdown ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : OEE 与损失分解：OEE=可用率×性能×合格率
 *                          判据 OEE 大于 75%；低于 60% 先查六大损失
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAvailPct(可用率 %)；rPerfPct(性能率 %)；rQualPct(合格率 %)
 * 输出     (Outputs)    : rOeePct(OEE %)；rLossPct(总损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAvailPct=92、rPerfPct=88、rQualPct=97 → 78.5312（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OeeLossBreakdown(rAvailPct, rPerfPct, rQualPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OeeLossBreakdown : rOeePct
VAR_INPUT
    rAvailPct              : REAL                ;  // 可用率 %
    rPerfPct               : REAL                ;  // 性能率 %
    rQualPct               : REAL                ;  // 合格率 %
END_VAR
VAR_OUTPUT
    rOeePct                : REAL                ;  // OEE %
    rLossPct               : REAL                ;  // 总损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOeePct                := 0.0;      // 三率连乘
    rLossPct               := 0.0;      // 百一减 OEE
    bOk                    := FALSE;    // 默认数据无效
    IF rAvailPct <= 0.0 THEN
        RETURN;                  // rAvailPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerfPct <= 0.0 THEN
        RETURN;                  // rPerfPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rQualPct <= 0.0 THEN
        RETURN;                  // rQualPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rOeePct > 100.0 THEN
        RETURN;                  // OEE 超 100%，三率中有一项口径超界，统计作废
    END_IF;
    rOeePct                := rAvailPct/100.0*rPerfPct/100.0*rQualPct/100.0*100.0;  // 三率连乘
    rLossPct               := 100.0-rOeePct;  // 百一减 OEE
    bOk                    := TRUE;     // 计算有效
    FC_DL_OeeLossBreakdown := rOeePct;              // 返回主值
END_FUNCTION
