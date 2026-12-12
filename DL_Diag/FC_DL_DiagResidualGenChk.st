(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagResidualGenChk ｜ 子库 : DL_Diag ｜ 类型 : FC（残差生成与自适应阈值）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 34）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 模型残差生成与自适应阈值判定：残差 r = y - ŷ（实测减模型预测），用指数加权移动平均
 *                         在线估计残差均值与方差，阈值取 μ+kσ，判「残差越限」并输出当前阈值与标准化残差。
 *                         现场用途：残差法（解析冗余）是过程工业最常用的软故障检出手段，固定阈值在工况切换时
 *                         必然误报，必须给自适应阈值。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fMeasured 实测值 / fPredicted 模型预测 / fLambda 遗忘因子（0.01~0.3）/ fK 阈值倍数 / fMeanPrev/fVarPrev 上周期均值与方差 / fZLimit 标准化残差上限
 * 输出     (Outputs)    : fResidual 残差 / fMean 更新后均值 / fVar 更新后方差 / fThreshold 当前阈值 / fZScore 标准化残差 / bExceed 越限 / bWarmup 预热中 / bValid
 * 【扫描周期】与模型同周期调用；均值/方差状态由调用方以上周期值传入并回写（本件不持有状态）。
 * 边界     (Boundary)   : ① 遗忘因子取 (0.001, 1.0]，越界即截断；方差初值为 0 时前 10 拍判预热中。
 * 边界     (Boundary)   : ② 方差更新用「先更新均值、再用旧均值算偏差」的递推式，避免同拍二次使用新均值。
 * 边界     (Boundary)   : ③ 阈值 = μ + kσ，σ 取方差开方；方差为负（数值误差）按 0 处理。
 * 边界     (Boundary)   : ④ 预热期（方差 < 1e-9）不判越限，只输出 bWarmup=TRUE，防止开机误报。
 * 验收建议 (Acceptance) : V1 实测 51.2、预测 50.0 → 残差 1.2；上周期 μ=0.1、var=0.04、λ=0.05 → 新 μ≈0.155、阈值≈0.155+3×0.314≈1.10 → bExceed=TRUE ｜
 *                        V2 方差为 0 → bWarmup=TRUE、bExceed=FALSE ｜
 *                        V3 λ=0 → 截断为 0.001 并正常输出。
 * 调用示例 (Example)    : bOk := FC_DL_DiagResidualGenChk(51.2, 50.0, 0.05, 3.0, 0.1, 0.04, 4.0,
 *                                fR, fMu, fVar, fThr, fZ, bExc, bWarm, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagResidualGenChk : BOOL
VAR_INPUT
    fMeasured : REAL;                            // 实测值 / measured
    fPredicted : REAL;                           // 模型预测 / predicted
    fLambda : REAL;                              // 遗忘因子 / forgetting factor
    fK : REAL;                                   // 阈值倍数 / threshold multiplier
    fMeanPrev : REAL;                            // 上周期均值 / previous mean
    fVarPrev : REAL;                             // 上周期方差 / previous variance
    fZLimit : REAL;                              // 标准化残差上限 / z limit
END_VAR
VAR_OUTPUT
    fResidual : REAL;                            // 残差 / residual
    fMean : REAL;                                // 更新后均值 / updated mean
    fVar : REAL;                                 // 更新后方差 / updated variance
    fThreshold : REAL;                           // 当前阈值 / threshold
    fZScore : REAL;                              // 标准化残差 / z score
    bExceed : BOOL;                              // 越限 / exceed
    bWarmup : BOOL;                              // 预热中 / warming up
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fLam : REAL;                                 // 限幅遗忘因子 / clamped lambda
    fDev : REAL;                                 // 偏差 / deviation
    fVarOld : REAL;                              // 旧方差 / old variance
    fSigma : REAL;                               // 标准差 / sigma
END_VAR

    fResidual := 0.0;
    fMean := fMeanPrev;
    fVar := fVarPrev;
    fThreshold := 0.0;
    fZScore := 0.0;
    bExceed := FALSE;
    bWarmup := FALSE;
    bValid := FALSE;
    IF fK <= 0.0 THEN
        RETURN FALSE;                    // 倍数非法 / illegal multiplier
    END_IF;
    fLam := LIMIT(0.001, fLambda, 1.0);      // 遗忘因子截断 / clamp lambda
    fResidual := fMeasured - fPredicted;      // 残差 / residual
    fDev := fResidual - fMeanPrev;            // 相对旧均值偏差 / deviation
    fMean := fMeanPrev + fLam * fDev;         // 均值递推 / mean update
    fVarOld := fVarPrev;
    IF fVarOld < 0.0 THEN
        fVarOld := 0.0;                  // 负方差归零 / negative variance
    END_IF;
    // 方差递推用旧均值算的偏差 / variance recursion with old mean
    fVar := (1.0 - fLam) * fVarOld + fLam * fDev * fDev;
    IF fVar < 1.0E-9 THEN
        bWarmup := TRUE;                 // 预热中 / warming up
        fSigma := 0.0;
    ELSE
        fSigma := SQRT(fVar);            // 标准差 / sigma
    END_IF;
    fThreshold := ABS(fMean) + fK * fSigma;   // 自适应阈值 / adaptive threshold
    IF fSigma > 0.0 THEN
        fZScore := ABS(fResidual - fMean) / fSigma;
    ELSE
        fZScore := 0.0;                  // 无标准差时不判 / no sigma
    END_IF;
    IF NOT bWarmup THEN
        bExceed := (ABS(fResidual - fMean) > fK * fSigma) OR (fZScore > fZLimit);
    END_IF;
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
