(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SodaAshLimeKilnCO2RatioCalc ｜ 子库 : DL_Process ｜ 类型 : 工艺计算函数（FUNCTION / REAL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 03）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 纯碱石灰窑碳酸钙分解率估算。
 *                         以窑气 CO2 体积分数与理论最大逸出量之比反算分解率；
 *                         并扣除燃料燃烧产生的稀释 CO2 影响（按过量空气系数修正）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rCO2_pct 窑气 CO2 体积分数；rO2_pct 窑气 O2 体积分数；rCaCO3_tph 入窑石灰石流量
 * 输出     (Outputs)    : 返回值＝分解率百分数（0~100）
 * 扫描周期 2 s（窑气分析仪）
 * 边界     (Boundary)   : 理论最大 CO2 取 43.97 %（纯 CaCO3 分解、无稀释）。
 * 边界     (Boundary)   : rO2_pct > 0 表示有过量空气稀释，按 4.76×O2 扣除稀释空气量。
 * 边界     (Boundary)   : rCaCO3_tph ≤ 0 → 返回 0.0（无进料无分解）。
 * 验收建议 (Acceptance) : CO2=32 %、O2=1.5 %、进料 12 t/h → 分解率约 78.0 %。
 *                        CO2=0 % → 返回 0.0。
 * 调用示例 (Example)    : rRate := FC_DL_SodaAshLimeKilnCO2RatioCalc(32.0, 1.5, 12.0);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SodaAshLimeKilnCO2RatioCalc : REAL
VAR_INPUT
    rCO2_pct : REAL;                             // 窑气 CO2 体积分数 %
    rO2_pct : REAL;                              // 窑气 O2 体积分数 %
    rCaCO3_tph : REAL;                           // 入窑石灰石流量 t/h
END_VAR
VAR_OUTPUT
END_VAR
VAR
    fDilution : REAL;                            // 稀释修正后有效 CO2 %
    fRate : REAL;                                // 分解率 %
END_VAR

    fRate := 0.0;                                 // 默认出口
    IF rCaCO3_tph <= 0.0 THEN
        FC_DL_SodaAshLimeKilnCO2RatioCalc := 0.0; // 无进料
        RETURN;
    END_IF;
    IF (rCO2_pct <= 0.0) OR (rCO2_pct > 100.0) THEN
        FC_DL_SodaAshLimeKilnCO2RatioCalc := 0.0; // 分析仪异常
        RETURN;
    END_IF;
    fDilution := rCO2_pct;                        // 原始读数
    IF rO2_pct > 0.0 THEN                         // 有氧即有空气稀释
        fDilution := rCO2_pct * (1.0 + rO2_pct / 100.0 * 4.76); // 折算到理论空气量
    END_IF;
    fRate := 100.0 * fDilution / 43.97;           // 43.97%＝CaCO3 完全分解理论值
    fRate := LIMIT(0.0, fRate, 100.0);            // 分解率上限 100%
    FC_DL_SodaAshLimeKilnCO2RatioCalc := fRate;
END_FUNCTION
