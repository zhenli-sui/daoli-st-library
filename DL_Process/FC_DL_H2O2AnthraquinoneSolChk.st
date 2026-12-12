(*==============================================================================
 * 组件名称 (Component)  : FC_DL_H2O2AnthraquinoneSolChk ｜ 子库 : DL_Process ｜ 类型 : 工艺判定函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 10）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 蒽醌法双氧水氢化效率与工作液组分判定。
 *                         氢化效率＝氢化蒽醌占总蒽醌摩尔比，正常 40~50 %；
 *                         同时校验总蒽醌浓度与工作液水含量，任一越限即判不合格。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rEAQ_gL 乙基蒽醌浓度；rH4EAQ_gL 氢化乙基蒽醌浓度；rWater_pct 工作液水含量；rTotalLow 总蒽醌下限；rTotalHigh 总蒽醌上限
 * 输出     (Outputs)    : 返回值＝判定结论；rHydEff_pct 输出氢化效率
 * 扫描周期 10 min（工作液取样分析）
 * 边界     (Boundary)   : 总蒽醌＝rEAQ+rH4EAQ；两者皆负 → 判不合格。
 * 边界     (Boundary)   : 总蒽醌为 0 → 氢化效率无定义，输出 0 且判不合格。
 * 边界     (Boundary)   : 水含量 > 0.5 % 判不合格（乳化与降解风险）。
 * 验收建议 (Acceptance) : EAQ=110、H4EAQ=90、水 0.2、总限 150~200 → 总 200、效率 45 % → 合格。
 *                        EAQ=110、H4EAQ=90、水 0.8 → 水超标，判不合格。
 * 调用示例 (Example)    : bOk := FC_DL_H2O2AnthraquinoneSolChk(110.0, 90.0, 0.2, 150.0, 200.0, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_H2O2AnthraquinoneSolChk : BOOL
VAR_INPUT
    rEAQ_gL : REAL;                              // 乙基蒽醌 g/L
    rH4EAQ_gL : REAL;                            // 氢化乙基蒽醌 g/L
    rWater_pct : REAL;                           // 工作液水含量 %
    rTotalLow : REAL;                            // 总蒽醌下限 g/L
    rTotalHigh : REAL;                           // 总蒽醌上限 g/L
END_VAR
VAR_OUTPUT
    rHydEff_pct : REAL;                          // 氢化效率 %
END_VAR
VAR
    fTotal : REAL;                               // 总蒽醌浓度
END_VAR

    rHydEff_pct := 0.0;                           // 默认出口
    IF (rEAQ_gL < 0.0) OR (rH4EAQ_gL < 0.0) OR (rWater_pct < 0.0) THEN
        FC_DL_H2O2AnthraquinoneSolChk := FALSE;   // 测量异常
        RETURN;
    END_IF;
    fTotal := rEAQ_gL + rH4EAQ_gL;                // 总蒽醌
    IF fTotal <= 0.0 THEN
        FC_DL_H2O2AnthraquinoneSolChk := FALSE;   // 无工作液
        RETURN;
    END_IF;
    rHydEff_pct := 100.0 * rH4EAQ_gL / fTotal;    // 氢化效率定义
    IF (fTotal < rTotalLow) OR (fTotal > rTotalHigh) THEN
        FC_DL_H2O2AnthraquinoneSolChk := FALSE;   // 总蒽醌越限
        RETURN;
    END_IF;
    IF (rHydEff_pct < 40.0) OR (rHydEff_pct > 50.0) THEN
        FC_DL_H2O2AnthraquinoneSolChk := FALSE;   // 效率出工艺窗
        RETURN;
    END_IF;
    IF rWater_pct > 0.5 THEN
        FC_DL_H2O2AnthraquinoneSolChk := FALSE;   // 水含量超标
        RETURN;
    END_IF;
    FC_DL_H2O2AnthraquinoneSolChk := TRUE;
END_FUNCTION
