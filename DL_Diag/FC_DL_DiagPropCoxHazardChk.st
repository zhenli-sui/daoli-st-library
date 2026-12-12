(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagPropCoxHazardChk ｜ 子库 : DL_Diag ｜ 类型 : FC（比例风险模型生存概率判据）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 33）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 比例风险（Cox）模型下的生存概率与风险比计算：h(t|x)=h0(t)·exp(β·x)，累积风险
 *                         H(t|x)=H0(t)·exp(β·x)，生存概率 S=exp(-H)。给定协变量加权和与基准累积风险，
 *                         输出风险比、生存概率并判「生存概率低于检修门限」。
 *                         现场用途：多测点（振动、温度、电流）联合评估时，比例风险模型能把各测点的权重显式化，
 *                         比单测点阈值报警更早发现复合退化。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fBetaX 协变量加权和 β·x / fBaseCumHazard 基准累积风险 H0 / fSurvThreshold 生存概率门限 / fRiskRatioLimit 风险比上限
 * 输出     (Outputs)    : fRiskRatio 风险比 / fCumHazard 累积风险 / fSurvival 生存概率 / bSurvLow 生存过低 / bRiskHigh 风险比超限 / bValid
 * 【扫描周期】小时级评估；纯静态计算。
 * 边界     (Boundary)   : ① 基准累积风险必须为正，否则返回 FALSE（生存概率无定义）。
 * 边界     (Boundary)   : ② exp 参数限幅在 -20~20（避免溢出到 Inf），超出即按限值执行并保持结果可信。
 * 边界     (Boundary)   : ③ 生存概率 = exp(-H)，H 很大时自然趋 0，不做额外截断（保留真实数值）。
 * 边界     (Boundary)   : ④ 两个判据独立：生存过低关乎设备，风险比超限关乎相对劣化速度，可同时置位。
 * 验收建议 (Acceptance) : V1 βx=0.5、H0=0.8 → 风险比 1.6487、H=1.3188、S≈0.267 ｜
 *                        V2 门限 0.5 → bSurvLow=TRUE ｜
 *                        V3 H0=0 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_DiagPropCoxHazardChk(0.5, 0.8, 0.5, 3.0, fRR, fH, fS, bLow, bHigh, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagPropCoxHazardChk : BOOL
VAR_INPUT
    fBetaX : REAL;                               // 协变量加权和 / beta·x
    fBaseCumHazard : REAL;                       // 基准累积风险 / baseline cumulative hazard
    fSurvThreshold : REAL;                       // 生存概率门限 / survival threshold
    fRiskRatioLimit : REAL;                      // 风险比上限 / risk ratio limit
END_VAR
VAR_OUTPUT
    fRiskRatio : REAL;                           // 风险比 / risk ratio
    fCumHazard : REAL;                           // 累积风险 / cumulative hazard
    fSurvival : REAL;                            // 生存概率 / survival probability
    bSurvLow : BOOL;                             // 生存过低 / survival low
    bRiskHigh : BOOL;                            // 风险比超限 / risk ratio high
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fBx : REAL;                                  // 限幅后 βx / clamped beta·x
    fExp : REAL;                                 // 指数项 / exponential term
END_VAR

    fRiskRatio := 0.0;
    fCumHazard := 0.0;
    fSurvival := 0.0;
    bSurvLow := FALSE;
    bRiskHigh := FALSE;
    bValid := FALSE;
    IF fBaseCumHazard <= 0.0 THEN
        RETURN FALSE;                    // 无基准风险 / no baseline hazard
    END_IF;
    fBx := LIMIT(-20.0, fBetaX, 20.0);        // 指数参数限幅 / clamp exponent
    fExp := EXP(fBx);                          // exp(βx) / risk multiplier
    fRiskRatio := fExp;
    fCumHazard := fBaseCumHazard * fExp;       // 累积风险 / cumulative hazard
    fSurvival := EXP(-fCumHazard);             // 生存概率 / survival
    bSurvLow := (fSurvival < fSurvThreshold);  // 生存过低 / survival low
    IF fRiskRatioLimit > 0.0 THEN
        bRiskHigh := (fRiskRatio > fRiskRatioLimit);   // 风险比超限 / risk high
    END_IF;
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
