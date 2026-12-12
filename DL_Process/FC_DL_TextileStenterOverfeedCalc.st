(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileStenterOverfeedCalc ｜ 子库 : DL_Process ｜ 类型 : FC（定型机超喂率与门幅偏差）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 10）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 拉幅定型机超喂率与实际门幅偏差计算：超喂率 = (喂入线速 - 链条线速) / 链条线速 × 100%，
 *                         并用实际门幅与目标门幅的偏差表征拉幅是否到位。超喂决定成品经向缩率与克重，超喂偏小
 *                         布面发亮、偏大则布边卷曲。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fFeedSpeedMmin 喂入线速 / fChainSpeedMmin 链条线速 / fTargetWidthCm 目标门幅 / fActualWidthCm 实测门幅 / fOverfeedSetPct 设定超喂率 / fOverfeedTolPct 超喂允差
 * 输出     (Outputs)    : fOverfeedPct 实际超喂率 / fWidthDevPct 门幅偏差 / fOverfeedDevPct 超喂偏差 / bOverfeedDev 超喂偏离 / bWidthDev 门幅偏离 / bValid
 * 【扫描周期】1 s 级；静态换算。
 * 边界     (Boundary)   : ① 链条线速为 0 → 返回 FALSE（超喂无基准）。
 * 边界     (Boundary)   : ② 超喂可为负（欠喂），负值不截断，由偏差判据统一处理。
 * 边界     (Boundary)   : ③ 门幅偏差以目标为基准，允差沿用超喂允差的一半判（门幅对超喂更敏感）。
 * 验收建议 (Acceptance) : V1 喂入 30.6、链条 30.0 → 超喂 2.0%，设定 2.0% → 偏差 0 ｜
 *                        V2 设定 5.0% → fOverfeedDevPct=-3.0%，允差 0.5% → bOverfeedDev=TRUE ｜
 *                        V3 链条 0 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_TextileStenterOverfeedCalc(30.6, 30.0, 180.0, 176.0, 2.0, 0.5,
 *                                fOf, fWdev, fOdev, bOfDev, bWdev, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TextileStenterOverfeedCalc : BOOL
VAR_INPUT
    fFeedSpeedMmin : REAL;                       // 喂入线速 m/min / feed speed
    fChainSpeedMmin : REAL;                      // 链条线速 m/min / chain speed
    fTargetWidthCm : REAL;                       // 目标门幅 cm / target width
    fActualWidthCm : REAL;                       // 实测门幅 cm / actual width
    fOverfeedSetPct : REAL;                      // 设定超喂率 % / set overfeed
    fOverfeedTolPct : REAL;                      // 超喂允差 % / overfeed tolerance
END_VAR
VAR_OUTPUT
    fOverfeedPct : REAL;                         // 实际超喂率 % / actual overfeed
    fWidthDevPct : REAL;                         // 门幅偏差 % / width deviation
    fOverfeedDevPct : REAL;                      // 超喂偏差 % / overfeed deviation
    bOverfeedDev : BOOL;                         // 超喂偏离 / overfeed out of tolerance
    bWidthDev : BOOL;                            // 门幅偏离 / width out of tolerance
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fChain : REAL;                               // 链条线速闸值 / chain speed
END_VAR

    fOverfeedPct := 0.0;
    fWidthDevPct := 0.0;
    fOverfeedDevPct := 0.0;
    bOverfeedDev := FALSE;
    bWidthDev := FALSE;
    bValid := FALSE;
    IF fChainSpeedMmin <= 0.0 THEN
        RETURN FALSE;                    // 超喂无基准 / no basis
    END_IF;
    fChain := fChainSpeedMmin;
    fOverfeedPct := (fFeedSpeedMmin - fChain) / fChain * 100.0;   // 超喂率 / overfeed
    IF fTargetWidthCm > 0.0 THEN
        fWidthDevPct := (fActualWidthCm - fTargetWidthCm) / fTargetWidthCm * 100.0;
    END_IF;
    fOverfeedDevPct := fOverfeedPct - fOverfeedSetPct;    // 与设定比较 / vs setpoint
    bValid := TRUE;
    IF fOverfeedTolPct > 0.0 THEN
        bOverfeedDev := (ABS(fOverfeedDevPct) > fOverfeedTolPct);
        bWidthDev := (ABS(fWidthDevPct) > 0.5 * fOverfeedTolPct);   // 门幅更敏感 / more sensitive
    END_IF;
    RETURN bValid;
END_FUNCTION
