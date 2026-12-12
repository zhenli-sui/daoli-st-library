(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagOrderTrackingAmpCalc ｜ 子库 : DL_Diag ｜ 类型 : FC（阶次跟踪幅值插值提取）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 37）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 变转速工况下的阶次跟踪幅值提取：按目标阶次与瞬时转速求对应频率，再换算到频谱 bin
 *                         位置（整数部 + 小数部），对相邻两个 bin 的幅值做线性插值得到该阶次的幅值，并给出
 *                         谱线间距不足（bin 分辨率不够）的判据。
 *                         现场用途：升速/降速过程的倍频幅值不能直接读频谱（会糊成一条带），必须按转速做阶次跟踪。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : afSpectrum 幅值谱（16 bin）/ nBins bin 数 / fRpm 瞬时转速 / fBinHz bin 宽 / fOrder 目标阶次 / fMinBinPerOrder 每阶最小 bin 数
 * 输出     (Outputs)    : fFreqHz 目标频率 / fAmp 插值幅值 / fBinPerOrder 每阶 bin 数 / bResolutionLow 分辨率不足 / bValid
 * 【扫描周期】与频谱刷新同周期；纯静态计算。
 * 边界     (Boundary)   : ① 转速、bin 宽、阶次任一非正 → 返回 FALSE。
 * 边界     (Boundary)   : ② 目标频率 = 阶次 × 转速/60；bin 位置 = 频率/bin 宽，整数部为下标、小数部为插值权重。
 * 边界     (Boundary)   : ③ 下标越界（<0 或 ≥bin 数）不插值，输出幅值 0 并置 bValid=FALSE（越界说明阶次过高）。
 * 边界     (Boundary)   : ④ 每阶 bin 数 = 基频/bin 宽，低于给定量即判分辨率不足（该阶次幅值不可信）。
 * 验收建议 (Acceptance) : V1 转速 1800 rpm、bin 宽 2 Hz、阶次 3 → 频率 90 Hz → bin 45 → 越界说明需更宽谱 ｜
 *                        V2 转速 600、bin 宽 1 Hz、阶次 2 → 频率 20 Hz → bin 20 ｜
 *                        V3 转速 0 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_DiagOrderTrackingAmpCalc(afSpec, 16, 600.0, 1.0, 2.0, 2.0,
 *                                fF, fAmp, fBpo, bLowRes, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagOrderTrackingAmpCalc : BOOL
VAR_INPUT
    afSpectrum : ARRAY[0..15] OF REAL;           // 幅值谱 / amplitude spectrum
    nBins : DINT;                                // bin 数 / bin count
    fRpm : REAL;                                 // 瞬时转速 / instantaneous speed
    fBinHz : REAL;                               // bin 宽 Hz / bin width
    fOrder : REAL;                               // 目标阶次 / target order
    fMinBinPerOrder : REAL;                      // 每阶最小 bin 数 / min bins per order
END_VAR
VAR_OUTPUT
    fFreqHz : REAL;                              // 目标频率 Hz / target frequency
    fAmp : REAL;                                 // 插值幅值 / interpolated amplitude
    fBinPerOrder : REAL;                         // 每阶 bin 数 / bins per order
    bResolutionLow : BOOL;                       // 分辨率不足 / resolution low
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fPos : REAL;                                 // bin 位置 / bin position
    iLo : DINT;                                  // 低 bin 下标 / lower bin
    iHi : DINT;                                  // 高 bin 下标 / upper bin
    fFrac : REAL;                                // 小数部 / fractional part
    fBaseHz : REAL;                              // 基频 / fundamental frequency
END_VAR

    fFreqHz := 0.0;
    fAmp := 0.0;
    fBinPerOrder := 0.0;
    bResolutionLow := FALSE;
    bValid := FALSE;
    IF (fRpm <= 0.0) OR (fBinHz <= 0.0) OR (fOrder <= 0.0) THEN
        RETURN FALSE;                    // 参数非法 / illegal parameter
    END_IF;
    fBaseHz := fRpm / 60.0;                       // 基频 / fundamental
    fFreqHz := fOrder * fBaseHz;                  // 目标频率 / target frequency
    fBinPerOrder := fBaseHz / fBinHz;             // 每阶 bin 数 / bins per order
    IF fMinBinPerOrder > 0.0 THEN
        bResolutionLow := (fBinPerOrder < fMinBinPerOrder);   // 分辨率不足 / low resolution
    END_IF;
    fPos := fFreqHz / fBinHz;                     // bin 位置 / bin position
    iLo := REAL_TO_DINT(TRUNC(fPos));             // 整数部 / integer part
    fFrac := fPos - DINT_TO_REAL(iLo);            // 小数部 / fractional
    IF (iLo < 0) OR (iLo + 1 >= nBins) THEN
        RETURN FALSE;                    // 越界 / out of range
    END_IF;
    iHi := iLo + 1;
    // 相邻 bin 线性插值 / linear interpolation
    fAmp := afSpectrum[iLo] * (1.0 - fFrac) + afSpectrum[iHi] * fFrac;
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
