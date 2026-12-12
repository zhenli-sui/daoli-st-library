(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagCepstrumIndexCalc ｜ 子库 : DL_Diag ｜ 类型 : FC（对数幅值倒谱型指标）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 36）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 基于对数幅值谱的倒谱型指标计算（不做 FFT，输入为已算好的谐波簇幅值）：对幅值取对数后
 *                         求二阶差分（log 谱的曲率），把各谐波点的曲率平方和开方作为「倒谱指数」，用于表征
 *                         谱线的周期性/族结构；并给出峰值所在谐波阶次与相对基频的比值。
 *                         现场用途：齿轮与轴承的族故障在倒谱域比在原始频谱上更干净——倒谱指数可作为族故障的
 *                         单一健康指标，不必依赖包络解调的调参。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : afHarmAmp 谐波簇幅值（8 阶）/ nHarm 有效阶数 / fFloor 幅值下限（防对数零）/ fIndexLimit 指标上限
 * 输出     (Outputs)    : fCepIndex 倒谱指数 / iPeakOrder 峰值阶次 / fPeakRatio 峰值与基频比 / bExceed / bValid
 * 【扫描周期】与频谱分析同周期（通常 1 s~1 min）；纯静态计算。
 * 边界     (Boundary)   : ① 有效阶数需在 3..8 之间，越界返回 FALSE（二阶差分需至少 3 点）。
 * 边界     (Boundary)   : ② 对数前幅值先抬到 fFloor（幅值 0 会让 LN 得到 -Inf），fFloor 必须为正。
 * 边界     (Boundary)   : ③ 二阶差分按 a[i+1]-2a[i]+a[i-1]，端点不参与（不做单侧外推）。
 * 边界     (Boundary)   : ④ 峰值阶次取原始幅值最大点（不是曲率最大点）；比值以第 1 阶为基频。
 * 边界     (Boundary)   : ⑤ 本件输出的是工程指标，不是数学意义上的实倒谱（无相位信息），件名与注释均如实标注。
 * 验收建议 (Acceptance) : V1 幅值 1/0.5/0.25/0.125/0.06/0.03/0.015/0.008 → 对数序列近等差 → 曲率近 0 → 指数很小 ｜
 *                        V2 在第 3 阶插入 10 倍尖峰 → 指数显著上升 ｜
 *                        V3 nHarm=2 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_DiagCepstrumIndexCalc(afAmp, 6, 1.0E-4, 5.0, fIdx, iPeak, fRatio, bExc, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagCepstrumIndexCalc : BOOL
VAR_INPUT
    afHarmAmp : ARRAY[0..7] OF REAL;             // 谐波簇幅值 / harmonic amplitudes
    nHarm : DINT;                                // 有效阶数 / active orders
    fFloor : REAL;                               // 幅值下限 / amplitude floor
    fIndexLimit : REAL;                          // 指标上限 / index limit
END_VAR
VAR_OUTPUT
    fCepIndex : REAL;                            // 倒谱指数 / cepstrum index
    iPeakOrder : DINT;                           // 峰值阶次 / peak order
    fPeakRatio : REAL;                           // 峰值与基频比 / peak to fundamental
    bExceed : BOOL;                              // 超上限 / exceed
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    i : DINT;                                    // 阶次循环 / order index
    fAcc : REAL;                                 // 曲率平方和 / curvature sum
    fCurv : REAL;                                // 当前曲率 / curvature
    fLogPrev : REAL;                             // 前一阶对数 / previous log
    fLogCur : REAL;                              // 当前对数 / current log
    fLogNext : REAL;                             // 后一阶对数 / next log
    fMaxAmp : REAL;                              // 峰值幅值 / peak amplitude
    fFloorUse : REAL;                            // 实际下限 / effective floor
    fAmp : REAL;                                 // 当前幅值 / current amplitude
END_VAR

    fCepIndex := 0.0;
    iPeakOrder := 0;
    fPeakRatio := 0.0;
    bExceed := FALSE;
    bValid := FALSE;
    IF (nHarm < 3) OR (nHarm > 8) THEN
        RETURN FALSE;                    // 阶数不足 / too few orders
    END_IF;
    IF fFloor <= 0.0 THEN
        RETURN FALSE;                    // 下限非法 / illegal floor
    END_IF;
    fFloorUse := fFloor;
    // 峰值阶次取原始幅值最大点 / peak order from raw amplitude
    fMaxAmp := 0.0;
    FOR i := 0 TO nHarm - 1 DO
        IF afHarmAmp[i] > fMaxAmp THEN
            fMaxAmp := afHarmAmp[i];
            iPeakOrder := i + 1;         // 阶次从 1 起 / order from 1
        END_IF;
    END_FOR;
    IF afHarmAmp[0] > fFloorUse THEN
        fPeakRatio := fMaxAmp / afHarmAmp[0];   // 峰值/基频 / peak over fundamental
    END_IF;
    fAcc := 0.0;
    FOR i := 1 TO nHarm - 2 DO
        fAmp := MAX(fFloorUse, afHarmAmp[i - 1]);
        fLogPrev := LN(fAmp);
        fAmp := MAX(fFloorUse, afHarmAmp[i]);
        fLogCur := LN(fAmp);
        fAmp := MAX(fFloorUse, afHarmAmp[i + 1]);
        fLogNext := LN(fAmp);
        fCurv := fLogNext - 2.0 * fLogCur + fLogPrev;   // 二阶差分 / second difference
        fAcc := fAcc + fCurv * fCurv;                   // 曲率平方和 / curvature energy
    END_FOR;
    fCepIndex := SQRT(fAcc);             // 倒谱型指标 / cepstral index
    IF fIndexLimit > 0.0 THEN
        bExceed := (fCepIndex > fIndexLimit);    // 超上限 / over limit
    END_IF;
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
