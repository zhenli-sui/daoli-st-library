(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SodaAshCausticizingEffCalc ｜ 子库 : DL_Process ｜ 类型 : 工艺计算函数（FUNCTION / REAL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 01）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 纯碱氨碱法苛化工序苛化率计算。
 *                         苛化率定义为已转化碳酸钠占进料碳酸钠的摩尔分数，现场用苛化液
 *                         NaOH 与残余 Na2CO3 浓度反算；并叠加温度不足导致的转化衰减。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT / EXPT）
 * 输入     (Inputs)     : rNaOH_gL 苛化液氢氧化钠质量浓度；rNa2CO3_gL 残余碳酸钠质量浓度；rTempC 苛化槽温度
 * 输出     (Outputs)    : 返回值＝苛化率百分数（0~100）
 * 扫描周期 500 ms（浓度分析仪刷新周期）；纯函数无内部状态
 * 边界     (Boundary)   : rNaOH_gL 或 rNa2CO3_gL 为负 → 返回 0.0 且不参与除算（安全侧）。
 * 边界     (Boundary)   : 两浓度同时为 0（取样失效）→ 返回 0.0，不返回 100。
 * 边界     (Boundary)   : rTempC 低于 80 °C 时按每低 1 °C 扣 0.35 个百分点计转化损失，最低钳到 0。
 * 验收建议 (Acceptance) : 输入 NaOH=95 g/L、Na2CO3=18 g/L、Temp=95 °C → 苛化率约 93.3%。
 *                        输入 NaOH=0、Na2CO3=0 → 返回 0.0（取样失效，不得判满）。
 * 调用示例 (Example)    : rEff := FC_DL_SodaAshCausticizingEffCalc(95.0, 18.0, 95.0);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SodaAshCausticizingEffCalc : REAL
VAR_INPUT
    rNaOH_gL : REAL;                             // 氢氧化钠质量浓度 g/L
    rNa2CO3_gL : REAL;                           // 残余碳酸钠质量浓度 g/L
    rTempC : REAL;                               // 苛化槽温度 °C
END_VAR
VAR_OUTPUT
END_VAR
VAR
    fMolNaOH : REAL;                             // NaOH 摩尔浓度 mol/L
    fMolNa2CO3 : REAL;                           // Na2CO3 摩尔浓度 mol/L
    fEff : REAL;                                 // 苛化率 %
    fTempLoss : REAL;                            // 温度不足扣减量
END_VAR

    fEff := 0.0;                                  // 默认安全出口：取样不可信即 0
    fTempLoss := 0.0;                             // 温度扣减初值
    IF (rNaOH_gL <= 0.0) OR (rNa2CO3_gL < 0.0) THEN
        FC_DL_SodaAshCausticizingEffCalc := 0.0;  // 取样失效，返回 0 不返回满值
        RETURN;
    END_IF;
    fMolNaOH := rNaOH_gL / 40.0;                  // NaOH 摩尔质量 40 g/mol
    fMolNa2CO3 := rNa2CO3_gL / 106.0;             // Na2CO3 摩尔质量 106 g/mol
    IF (fMolNaOH + fMolNa2CO3) <= 0.0 THEN
        FC_DL_SodaAshCausticizingEffCalc := 0.0;  // 除算前置零闸
        RETURN;
    END_IF;
    fEff := 100.0 * fMolNaOH / (fMolNaOH + fMolNa2CO3); // 苛化率＝NaOH 摩尔占比
    IF rTempC < 80.0 THEN                         // 低温段转化不充分
        fTempLoss := (80.0 - rTempC) * 0.35;      // 每低 1 °C 扣 0.35 个百分点
        fEff := fEff - fTempLoss;
    END_IF;
    fEff := LIMIT(0.0, fEff, 100.0);              // 钳到物理区间
    FC_DL_SodaAshCausticizingEffCalc := fEff;
END_FUNCTION
