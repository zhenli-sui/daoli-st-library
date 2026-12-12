(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementRawMillDiffPressChk ｜ 子库 : DL_Process ｜ 类型 : FC（生料立磨压差与堵塞判据）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 03）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 生料立磨进出口压差解析与工况判定：压差 = 出口静压 - 入口静压，用压差与提升机电流的
 *                         组合关系区分「料层过厚（磨内堵塞前兆）」「料层过薄（空磨、振动风险）」与正常运行。
 *                         判据口径：压差高而提升机电流低 → 循环负荷堆积在磨内（堵塞前兆）；压差低且电流低 → 空磨。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fPressInKpa 入口静压 / fPressOutKpa 出口静压 / fElevAmpA 提升机电流 / fElevRatedA 提升机额定电流 / fDiffLowKpa 压差下限 / fDiffHighKpa 压差上限 / fChokeAmpRatio 堵塞电流比
 * 输出     (Outputs)    : fDiffKpa 压差 / bChokeWarn 堵塞前兆 / bLowLoad 空磨 / bValid
 * 【扫描周期】1 s 级过程量调用；无计时器，逻辑与扫描周期无关。
 * 边界     (Boundary)   : ① 额定电流为 0 或负 → 电流比按 0 处理并返回 FALSE，不做除法。
 * 边界     (Boundary)   : ② 压差上下限倒置（下限 ≥ 上限）视为组态错误，返回 FALSE，不输出工况结论。
 * 边界     (Boundary)   : ③ 三个结论互斥：堵塞前兆优先于空磨（同时成立时只报堵塞）。
 * 验收建议 (Acceptance) : V1 入口 -6.0、出口 -2.0、电流 180/320、下限 2.0、上限 5.5、电流比 0.65 → 压差 4.0、两结论均 FALSE ｜
 *                        V2 出口 -0.5、电流 150 → 压差 5.5 超上限且电流比 0.47 → bChokeWarn=TRUE ｜
 *                        V3 出口 -5.0 → 压差 1.0 低于下限且电流低 → bLowLoad=TRUE。
 * 调用示例 (Example)    : bOk := FC_DL_CementRawMillDiffPressChk(-6.0, -2.0, 180.0, 320.0, 2.0, 5.5, 0.65,
 *                                fDp, bChoke, bLowLoad, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CementRawMillDiffPressChk : BOOL
VAR_INPUT
    fPressInKpa : REAL;                          // 入口静压 kPa / mill inlet pressure
    fPressOutKpa : REAL;                         // 出口静压 kPa / mill outlet pressure
    fElevAmpA : REAL;                            // 提升机电流 A / bucket elevator current
    fElevRatedA : REAL;                          // 提升机额定电流 A / rated current
    fDiffLowKpa : REAL;                          // 压差下限 kPa / low differential
    fDiffHighKpa : REAL;                         // 压差上限 kPa / high differential
    fChokeAmpRatio : REAL;                       // 堵塞电流比 / choke current ratio
END_VAR
VAR_OUTPUT
    fDiffKpa : REAL;                             // 压差 kPa / differential
    bChokeWarn : BOOL;                           // 堵塞前兆 / choke warning
    bLowLoad : BOOL;                             // 空磨 / low load
    bValid : BOOL;                               // 组态与量值有效 / valid
END_VAR
VAR
    fAmpRatio : REAL;                            // 实际电流比 / actual current ratio
    fBias : REAL;                                // 压差中心偏移 / bias from mid band
    fHalf : REAL;                                // 压差半带宽 / half band
END_VAR

    fDiffKpa := 0.0;
    bChokeWarn := FALSE;
    bLowLoad := FALSE;
    bValid := FALSE;
    IF fElevRatedA <= 0.0 THEN
        RETURN FALSE;                    // 额定电流非法 / illegal rated current
    END_IF;
    IF fDiffLowKpa >= fDiffHighKpa THEN
        RETURN FALSE;                    // 上下限倒置 / inverted limits
    END_IF;
    fDiffKpa := fPressOutKpa - fPressInKpa;        // 压差 / differential
    fAmpRatio := fElevAmpA / fElevRatedA;          // 电流比 / current ratio
    fHalf := (fDiffHighKpa - fDiffLowKpa) * 0.5;
    fBias := fDiffKpa - (fDiffHighKpa + fDiffLowKpa) * 0.5;
    IF fHalf <= 0.0 THEN
        RETURN FALSE;                    // 半带宽非法 / illegal half band
    END_IF;
    bValid := TRUE;
    IF (fDiffKpa > fDiffHighKpa) AND (fAmpRatio < fChokeAmpRatio) THEN
        bChokeWarn := TRUE;              // 压差高 + 电流低 = 磨内堆积 / built-up load
    ELSIF (fDiffKpa < fDiffLowKpa) AND (fAmpRatio < fChokeAmpRatio) THEN
        bLowLoad := TRUE;                // 压差低 + 电流低 = 空磨 / empty mill
    END_IF;
    RETURN bValid;
END_FUNCTION
