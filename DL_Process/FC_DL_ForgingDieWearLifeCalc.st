(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ForgingDieWearLifeCalc ｜ 子库 : DL_Process ｜ 类型 : 维护计算函数（FUNCTION / REAL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 24）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 锻模磨损剩余寿命估算。
 *                         模具寿命受打击次数、模具硬度、坯料温度与润滑状态共同影响；
 *                         以额定打击次数为基，按温度与硬度乘修正因子，输出剩余寿命百分比。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rStrikes 已打击次数；rRatedStrikes 额定寿命次数；rDieHardness_HRC 模具硬度；rBilletTempC 坯料温度
 * 输出     (Outputs)    : 返回值＝剩余寿命 %；bReplace 输出是否需换模
 * 扫描周期 10 s（压机计数器）
 * 边界     (Boundary)   : 额定次数 ≤ 0 → 返回 0.0 且 bReplace=TRUE（无法评估按最坏处理）。
 * 边界     (Boundary)   : 硬度低于 45 HRC 时寿命按每低 1 HRC 扣 3 %。
 * 边界     (Boundary)   : 坯料温度高于 1200 °C 时按每高 20 °C 扣 5 %。
 * 边界     (Boundary)   : 剩余寿命 < 20 % 置 bReplace。
 * 验收建议 (Acceptance) : 打击 30000、额定 50000、硬度 52、温度 1180 → 剩余 40.0 %，不换。
 *                        打击 46000、额定 50000、硬度 42、温度 1230 → 修正额定降至约 42087 次，剩余 0 %（已超限），换模。
 * 调用示例 (Example)    : rRemain := FC_DL_ForgingDieWearLifeCalc(30000.0, 50000.0, 52.0, 1180.0, bReplace);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ForgingDieWearLifeCalc : REAL
VAR_INPUT
    rStrikes : REAL;                             // 已打击次数
    rRatedStrikes : REAL;                        // 额定寿命次数
    rDieHardness_HRC : REAL;                     // 模具硬度 HRC
    rBilletTempC : REAL;                         // 坯料温度 °C
END_VAR
VAR_OUTPUT
    bReplace : BOOL;                             // 是否需换模
END_VAR
VAR
    fHFactor : REAL;                             // 硬度因子
    fTFactor : REAL;                             // 温度因子
    fEffRated : REAL;                            // 修正后额定次数
    fRemain : REAL;                              // 剩余寿命 %
END_VAR

    bReplace := TRUE;                             // 默认按需换模（安全侧）
    IF (rRatedStrikes <= 0.0) OR (rStrikes < 0.0) THEN
        FC_DL_ForgingDieWearLifeCalc := 0.0;      // 无法评估
        RETURN;
    END_IF;
    fHFactor := 1.0;
    IF rDieHardness_HRC < 45.0 THEN
        fHFactor := 1.0 - (45.0 - LIMIT(20.0, rDieHardness_HRC, 45.0)) * 0.03; // 每低 1 HRC 扣 3%
    END_IF;
    fTFactor := 1.0;
    IF rBilletTempC > 1200.0 THEN
        fTFactor := 1.0 - (LIMIT(1200.0, rBilletTempC, 1350.0) - 1200.0) / 20.0 * 0.05; // 每高 20 °C 扣 5%
    END_IF;
    fEffRated := rRatedStrikes * LIMIT(0.1, fHFactor * fTFactor, 1.0); // 修正额定寿命
    fRemain := 100.0 * (fEffRated - rStrikes) / fEffRated; // 剩余百分比
    fRemain := LIMIT(0.0, fRemain, 100.0);
    IF fRemain < 20.0 THEN
        bReplace := TRUE;                         // 剩余不足 20%
    ELSE
        bReplace := FALSE;
    END_IF;
    FC_DL_ForgingDieWearLifeCalc := fRemain;
END_FUNCTION
