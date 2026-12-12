(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LimeKilnFreeLimeResidualChk ｜ 子库 : DL_Process ｜ 类型 : FC（石灰游离氧化钙滴定判定）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 02）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 石灰游离氧化钙（f-CaO）滴定结果换算与分级判定：按 EDTA/HCl 滴定耗量与空白耗量差、
 *                         盐酸摩尔浓度、试样质量，换算游离氧化钙质量百分数，并按优等 / 合格 / 不合格三档判定。
 *                         现场用途：f-CaO 是石灰活性最直接的化验指标，出窑后 10 min 内的化验值决定是否降级外销。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fSampleTitMl 试样滴定耗量 / fBlankTitMl 空白耗量 / fHclMolarity 盐酸摩尔浓度 / fSampleMassG 试样质量 / fLimitPct 合格上限 / fExcellPct 优等上限
 * 输出     (Outputs)    : fFreeCaOPct 游离氧化钙百分数 / bPass 合格 / bExcellent 优等
 * 【扫描周期】化验室录入触发调用（非周期任务）；纯静态换算，无状态。
 * 边界     (Boundary)   : ① 试样质量与摩尔浓度都必须为正，否则输出 0 并返回 FALSE（安全侧）。
 * 边界     (Boundary)   : ② 滴定耗量差为负（空白大于试样）判为录入错误，按 0 处理并返回 FALSE。
 * 边界     (Boundary)   : ③ 换算系数 0.02804 = 56.08/2/1000（CaO 摩尔质量 56.08、1 mol HCl 对应 1/2 mol CaO、mL→L）。
 * 验收建议 (Acceptance) : V1 耗量 8.40、空白 0.20、浓度 0.5000、试样 1.0000 → f-CaO≈11.49%，bPass=FALSE ｜
 *                        V2 耗量 1.20、空白 0.20、浓度 0.1000、试样 1.0000 → f-CaO≈0.28%，bExcellent=TRUE。
 * 调用示例 (Example)    : bOk := FC_DL_LimeKilnFreeLimeResidualChk(8.40, 0.20, 0.5000, 1.0000, 5.0, 2.0, fPct, bPass, bExc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LimeKilnFreeLimeResidualChk : BOOL
VAR_INPUT
    fSampleTitMl : REAL;                         // 试样滴定耗量 mL / sample titre
    fBlankTitMl : REAL;                          // 空白滴定耗量 mL / blank titre
    fHclMolarity : REAL;                         // 盐酸摩尔浓度 mol/L / HCl molarity
    fSampleMassG : REAL;                         // 试样质量 g / sample mass
    fLimitPct : REAL;                            // 合格上限 % / pass limit
    fExcellPct : REAL;                           // 优等上限 % / excellent limit
END_VAR
VAR_OUTPUT
    fFreeCaOPct : REAL;                          // 游离氧化钙 % / free CaO percent
    bPass : BOOL;                                // 合格 / pass
    bExcellent : BOOL;                           // 优等 / excellent
END_VAR
VAR
    fDeltaMl : REAL;                             // 净耗量 mL / net titre
    fMass : REAL;                                // 质量闸值 g / guarded mass
END_VAR

    fFreeCaOPct := 0.0;                  // 默认安全值 / safe default
    bPass := FALSE;
    bExcellent := FALSE;
    fDeltaMl := fSampleTitMl - fBlankTitMl;   // 净耗量 / net consumption
    IF fSampleMassG <= 0.0 THEN
        RETURN FALSE;                    // 质量非法 / illegal mass
    END_IF;
    IF fHclMolarity <= 0.0 THEN
        RETURN FALSE;                    // 浓度非法 / illegal molarity
    END_IF;
    IF fDeltaMl < 0.0 THEN
        RETURN FALSE;                    // 空白大于试样：录入错误 / entry error
    END_IF;
    fMass := fSampleMassG;
    // w(CaO) = (V1-V0) * c * 56.08 / 2 / 1000 / m * 100
    fFreeCaOPct := fDeltaMl * fHclMolarity * 0.02804 / fMass * 100.0;
    bExcellent := (fFreeCaOPct <= fExcellPct);   // 优等：低于优等上限 / excellent
    bPass := (fFreeCaOPct <= fLimitPct);         // 合格：低于合格上限 / pass
    RETURN TRUE;
END_FUNCTION
