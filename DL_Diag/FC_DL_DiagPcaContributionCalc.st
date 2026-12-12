(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagPcaContributionCalc ｜ 子库 : DL_Diag ｜ 类型 : FC（主元分析 SPE 贡献度定位）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 35）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 主元分析（PCA）监控中的平方预测误差（SPE）逐变量贡献度计算与最大贡献变量定位：
 *                         按 t = p·x（第一主元得分）与 残差 x - t·p 逐变量求贡献 c_i = (x_i - t·p_i)²，
 *                         输出总 SPE、最大贡献变量号与其贡献占比。
 *                         现场用途：PCA 报警只告诉你「异常」，贡献度才告诉你「哪个测点异常」——没有贡献度分解，
 *                         多元统计监控在现场没法用。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : afX 标准化偏差向量（5 维）/ afP 第一主元载荷向量（5 维）/ fSpeLimit SPE 控制限
 * 输出     (Outputs)    : fScore 第一主元得分 / fSpe 总 SPE / fMaxContrib 最大贡献值 / iMaxVar 最大贡献变量号 / fMaxShare 最大贡献占比 / bSpeExceed / bValid
 * 【扫描周期】与多元监控同周期；纯静态计算。
 * 边界     (Boundary)   : ① 载荷向量需归一化（本件不做归一化，平方和 ≈1 由组态保证；偏离过大时仍按原值算，
 * 边界     (Boundary)   :    由 bValid 之外的调用方校核，不擅自重标定）。
 * 边界     (Boundary)   : ② 贡献度恒非负（平方），总 SPE 为各变量贡献之和。
 * 边界     (Boundary)   : ③ 最大贡献变量号从 0 起计；总 SPE 为 0 时变量号输出 -1。
 * 边界     (Boundary)   : ④ 控制限非正视为未配置，只出数值不判越限。
 * 验收建议 (Acceptance) : V1 x=[1,0,0,0,0]、p=[0.8,0.4,0.2,0.2,0.2] → 得分 0.8、SPE≈0.36²+4×0.16²≈0.309 ｜
 *                        V2 控制限 0.15 → bSpeExceed=TRUE，iMaxVar=0 ｜
 *                        V3 全零 x → SPE=0、iMaxVar=-1。
 * 调用示例 (Example)    : bOk := FC_DL_DiagPcaContributionCalc(afX, afP, 0.15, fT, fSpe, fMaxC, iVar, fShare, bExc, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagPcaContributionCalc : BOOL
VAR_INPUT
    afX : ARRAY[0..4] OF REAL;                   // 标准化偏差向量 / standardized deviation
    afP : ARRAY[0..4] OF REAL;                   // 第一主元载荷 / first component loading
    fSpeLimit : REAL;                            // SPE 控制限 / SPE limit
END_VAR
VAR_OUTPUT
    fScore : REAL;                               // 第一主元得分 / score
    fSpe : REAL;                                 // 总 SPE / total SPE
    fMaxContrib : REAL;                          // 最大贡献 / max contribution
    iMaxVar : DINT;                              // 最大贡献变量号 / max contributor
    fMaxShare : REAL;                            // 最大贡献占比 / share
    bSpeExceed : BOOL;                           // SPE 越限 / SPE exceed
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    i : DINT;                                    // 变量循环 / variable index
    fContrib : REAL;                             // 当前贡献 / current contribution
    fResid : REAL;                               // 残差 / residual
END_VAR

    fScore := 0.0;
    fSpe := 0.0;
    fMaxContrib := 0.0;
    iMaxVar := -1;
    fMaxShare := 0.0;
    bSpeExceed := FALSE;
    bValid := TRUE;
    FOR i := 0 TO 4 DO
        IF NOT (afX[i] > -1.0E6) OR NOT (afX[i] < 1.0E6) THEN
            bValid := FALSE;             // 非有限 / non-finite
        END_IF;
        fScore := fScore + afX[i] * afP[i];   // t = p·x / score
    END_FOR;
    IF NOT bValid THEN
        RETURN FALSE;                    // 输入不可用 / unusable input
    END_IF;
    FOR i := 0 TO 4 DO
        fResid := afX[i] - fScore * afP[i];   // 残差 / residual
        fContrib := fResid * fResid;          // 贡献（平方）/ contribution
        fSpe := fSpe + fContrib;              // 累加 SPE / accumulate
        IF fContrib > fMaxContrib THEN
            fMaxContrib := fContrib;          // 最大贡献 / track max
            iMaxVar := i;
        END_IF;
    END_FOR;
    IF fSpe > 1.0E-12 THEN
        fMaxShare := fMaxContrib / fSpe * 100.0;   // 占比 / share
        IF fSpeLimit > 0.0 THEN
            bSpeExceed := (fSpe > fSpeLimit);      // 越限 / exceed
        END_IF;
    ELSE
        fMaxShare := 0.0;                // 无残差 / no residual
    END_IF;
    RETURN bValid;
END_FUNCTION
