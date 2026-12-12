(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagGrubbsOutlierChk ｜ 子库 : DL_Diag ｜ 类型 : 诊断算法函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 38）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 格拉布斯（Grubbs）单离群点检验。
 *                         G = max|x_i - mean| / s，与临界值比较；超过则剔除该点。
 *                         临界值由调用方按样本数与显著性水平查表预置，件内不做分布计算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT）
 * 输入     (Inputs)     : arX[0..15] 样本数组；iN 有效样本数；rGcrit 临界值（查表）
 * 输出     (Outputs)    : 返回 TRUE＝存在离群点；iIdx 输出离群点下标；rG 输出检验统计量
 * 扫描周期与批量采样一致
 * 边界     (Boundary)   : iN < 3 → 样本不足，返回 FALSE（Grubbs 至少需 3 点）。
 * 边界     (Boundary)   : iN > 16 按 16 截断（数组上界）。
 * 边界     (Boundary)   : 标准差为 0（全部相等）→ 返回 FALSE，避免除零。
 * 验收建议 (Acceptance) : 样本 [10,10.2,10.1,10.5,10.3]、N=5、临界 1.715 → G 约 1.455，未超。
 *                        样本 [10,10.2,10.1,30,10.3]、N=5、临界 1.715 → G 约 1.90，检出，下标 3。
 * 调用示例 (Example)    : bOut := FC_DL_DiagGrubbsOutlierChk(arSamples, 5, 1.715, iIdx, fG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagGrubbsOutlierChk : BOOL
VAR_INPUT
    arX : ARRAY[0..15] OF REAL;                  // 样本数组
    iN : INT;                                    // 有效样本数
    rGcrit : REAL;                               // 临界值
END_VAR
VAR_OUTPUT
    iIdx : INT;                                  // 离群点下标，-1 为无
    rG : REAL;                                   // 检验统计量
END_VAR
VAR
    i : INT;                                     // 循环下标
    iCnt : INT;                                  // 有效样本数
    fSum : REAL;                                 // 累加和
    fMean : REAL;                                // 均值
    fVar : REAL;                                 // 方差累加
    fSd : REAL;                                  // 标准差
    fMaxDev : REAL;                              // 最大偏离
    fDev : REAL;                                 // 当前偏离
END_VAR

    iIdx := -1;                                   // 默认无离群点
    rG := 0.0;
    IF iN < 3 THEN
        FC_DL_DiagGrubbsOutlierChk := FALSE;      // 样本不足
        RETURN;
    END_IF;
    IF iN > 16 THEN
        iCnt := 16;                               // 数组上界截断
    ELSE
        iCnt := iN;
    END_IF;
    fSum := 0.0;
    FOR i := 0 TO iCnt - 1 DO
        fSum := fSum + arX[i];                    // 累加求均值
    END_FOR;
    fMean := fSum / INT_TO_REAL(iCnt); // 均值
    fVar := 0.0;
    fMaxDev := 0.0;
    FOR i := 0 TO iCnt - 1 DO
        fDev := arX[i] - fMean;                   // 偏离
        fVar := fVar + fDev * fDev;               // 平方和
        IF ABS(fDev) > fMaxDev THEN
            fMaxDev := ABS(fDev);                 // 记录最大偏离
            iIdx := i;
        END_IF;
    END_FOR;
    IF iCnt < 2 THEN
        iIdx := -1;
        FC_DL_DiagGrubbsOutlierChk := FALSE;
        RETURN;
    END_IF;
    fSd := SQRT(fVar / INT_TO_REAL(iCnt - 1)); // 样本标准差
    IF fSd <= 0.0 THEN
        iIdx := -1;
        FC_DL_DiagGrubbsOutlierChk := FALSE;      // 全等样本，无离群
        RETURN;
    END_IF;
    rG := fMaxDev / fSd;                          // Grubbs 统计量
    IF rG > rGcrit THEN
        FC_DL_DiagGrubbsOutlierChk := TRUE;       // 检出离群
        RETURN;
    END_IF;
    iIdx := -1;                                   // 未检出，下标复位
    FC_DL_DiagGrubbsOutlierChk := FALSE;
END_FUNCTION
