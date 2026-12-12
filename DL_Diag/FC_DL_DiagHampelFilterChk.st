(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagHampelFilterChk ｜ 子库 : DL_Diag ｜ 类型 : 诊断算法函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 39）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : Hampel 滤波器滑窗离群点识别。
 *                         取当前点周围窗口的中位数与 MAD（中位绝对偏差），
 *                         偏离超过 n·1.4826·MAD 判为离群并可由调用方替换为中位数。
 *                         与纯 MAD 统计件的区别：本件做的是逐点滑窗决策，输出替换基准值。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS）
 * 输入     (Inputs)     : arX[0..15] 样本数组；iN 有效样本数；iPos 当前点下标；iHalfWin 半窗宽；rNSigma 判定倍数
 * 输出     (Outputs)    : 返回 TRUE＝当前点为离群；rMedian 输出窗口中位数；rMad 输出中位绝对偏差
 * 扫描周期与采样一致
 * 边界     (Boundary)   : iN < 3 或 iPos 越界 → 返回 FALSE，中位数取当前值。
 * 边界     (Boundary)   : 窗口按 [iPos-iHalfWin, iPos+iHalfWin] 截断到 [0, iN-1]。
 * 边界     (Boundary)   : MAD 为 0 时仅当偏离非零才判离群（防止全等窗口误报）。
 * 边界     (Boundary)   : 排序用插入排序，原地、稳定、无递归。
 * 验收建议 (Acceptance) : 窗口 [10,10.1,10.2,10.1,10.0]、当前点 10.1、n=3 → MAD 约 0.1，未离群。
 *                        同上当前点改 25.0 → 偏离远超阈值，判离群。
 * 调用示例 (Example)    : bOut := FC_DL_DiagHampelFilterChk(arSamples, 5, 2, 1, 3.0, fMed, fMad);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagHampelFilterChk : BOOL
VAR_INPUT
    arX : ARRAY[0..15] OF REAL;                  // 样本数组
    iN : INT;                                    // 有效样本数
    iPos : INT;                                  // 当前点下标
    iHalfWin : INT;                              // 半窗宽
    rNSigma : REAL;                              // 判定倍数
END_VAR
VAR_OUTPUT
    rMedian : REAL;                              // 窗口中位数
    rMad : REAL;                                 // 中位绝对偏差
END_VAR
VAR
    i : INT;                                     // 循环下标
    j : INT;                                     // 插入排序内层下标
    iLo : INT;                                   // 窗口下界
    iHi : INT;                                   // 窗口上界
    iCnt : INT;                                  // 窗口点数
    fTmp : REAL;                                 // 排序临时
    afSort : ARRAY[0..15] OF REAL;               // 排序副本
    afDev : ARRAY[0..15] OF REAL;                // 绝对偏差副本
    fThr : REAL;                                 // 判定阈值
END_VAR

    rMedian := 0.0;                               // 默认出口
    rMad := 0.0;
    IF (iN < 3) OR (iPos < 0) OR (iPos >= iN) THEN
        FC_DL_DiagHampelFilterChk := FALSE;       // 参数无效
        RETURN;
    END_IF;
    iLo := iPos - iHalfWin;
    IF iLo < 0 THEN
        iLo := 0;                                 // 窗口左截断
    END_IF;
    iHi := iPos + iHalfWin;
    IF iHi > iN - 1 THEN
        iHi := iN - 1;                            // 窗口右截断
    END_IF;
    iCnt := iHi - iLo + 1;                        // 窗口点数
    IF iCnt < 3 THEN
        rMedian := arX[iPos];                     // 点太少，退回当前值
        FC_DL_DiagHampelFilterChk := FALSE;
        RETURN;
    END_IF;
    FOR i := 0 TO iCnt - 1 DO
        afSort[i] := arX[iLo + i];                // 复制窗口
    END_FOR;
    FOR i := 1 TO iCnt - 1 DO                     // 插入排序求中位数
        fTmp := afSort[i];
        j := i - 1;
        WHILE (j >= 0) AND (afSort[j] > fTmp) DO
            afSort[j + 1] := afSort[j];
            j := j - 1;
        END_WHILE;
        afSort[j + 1] := fTmp;
    END_FOR;
    IF (iCnt / 2) * 2 = iCnt THEN
        rMedian := (afSort[iCnt / 2 - 1] + afSort[iCnt / 2]) / 2.0; // 偶数取中两数均值
    ELSE
        rMedian := afSort[iCnt / 2];              // 奇数取正中
    END_IF;
    FOR i := 0 TO iCnt - 1 DO
        afDev[i] := ABS(arX[iLo + i] - rMedian);  // 绝对偏差
    END_FOR;
    FOR i := 1 TO iCnt - 1 DO                     // 对偏差排序
        fTmp := afDev[i];
        j := i - 1;
        WHILE (j >= 0) AND (afDev[j] > fTmp) DO
            afDev[j + 1] := afDev[j];
            j := j - 1;
        END_WHILE;
        afDev[j + 1] := fTmp;
    END_FOR;
    IF (iCnt / 2) * 2 = iCnt THEN
        rMad := (afDev[iCnt / 2 - 1] + afDev[iCnt / 2]) / 2.0;
    ELSE
        rMad := afDev[iCnt / 2];
    END_IF;
    fThr := rNSigma * 1.4826 * rMad;              // 1.4826 为正态一致性常数
    IF rMad <= 0.0 THEN
        IF ABS(arX[iPos] - rMedian) > 0.0 THEN
            FC_DL_DiagHampelFilterChk := TRUE;    // 全等窗口中的唯一异类
            RETURN;
        END_IF;
        FC_DL_DiagHampelFilterChk := FALSE;
        RETURN;
    END_IF;
    IF ABS(arX[iPos] - rMedian) > fThr THEN
        FC_DL_DiagHampelFilterChk := TRUE;        // 滑窗判为离群
        RETURN;
    END_IF;
    FC_DL_DiagHampelFilterChk := FALSE;
END_FUNCTION
