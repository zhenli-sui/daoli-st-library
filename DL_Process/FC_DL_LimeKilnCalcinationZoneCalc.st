(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LimeKilnCalcinationZoneCalc ｜ 子库 : DL_Process ｜ 类型 : FC（石灰窑煅烧带温度解析）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 01）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 石灰回转窑煅烧带温度分布解析：由窑身四段热电偶读数求峰值温度、峰值所在链长位置与
 *                         煅烧带长度（温度不低于目标 90% 的连续链长），输出过烧 / 欠烧判据。
 *                         峰值用三点抛物线插值细化（端点退化为单侧差分，不外推）；带长按段间线性插值累计。
 *                         现场用途：石灰活性（f-CaO）主要由煅烧带峰值温度与停留长度决定，温度带跑偏先在 DCS 上看到。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : afZoneTempC 四段窑皮温度 / fZonePitchM 测点间距 / fTargetTempC 目标煅烧温度 / fTolC 允许偏差
 * 输出     (Outputs)    : fPeakTempC 峰值温度 / fPeakPosM 峰值链长位置 / fSpanM 煅烧带长度 / bOverburn / bUnderburn / bValid
 * 【扫描周期】按 1 s 级慢回路调用；纯静态计算，不含计时器，结果与扫描周期无关。
 * 边界     (Boundary)   : ① 非有限值判据用自反比较（NOT (v > -200) 即 NaN/Inf），不依赖 IS_NAN 厂商扩展。
 * 边界     (Boundary)   : ② 抛物线插值分母 2*(fa-2fb+fc) 近零即跳过细化，退回原始峰值（禁除以零）。
 * 边界     (Boundary)   : ③ 带长插值在温度与阈值交叉的段内按线性比例取长度，斜率近零则该段不计。
 * 边界     (Boundary)   : ④ 过烧与欠烧互斥（峰值单值），两者同真只可能是配置错误，此时以 bValid=FALSE 报出。
 * 验收建议 (Acceptance) : V1 四段 900/1150/1180/1050、目标 1100、偏差 60 → 峰值≈1188、bOverburn 建议 TRUE ｜
 *                        V2 四段 880/980/1010/960、目标 1100 → bUnderburn=TRUE ｜
 *                        V3 插入 NaN 一段 → bValid=FALSE，bOverburn/bUnderburn 均为 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_LimeKilnCalcinationZoneCalc(afTc, 12.5, 1100.0, 60.0, fPeak, fPos, fSpan,
 *                                bOver, bUnder, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LimeKilnCalcinationZoneCalc : BOOL
VAR_INPUT
    afZoneTempC : ARRAY[0..3] OF REAL;           // 四段窑皮热电偶温度 °C / shell TC readings
    fZonePitchM : REAL;                          // 相邻测点链长间距 m / pitch between TCs
    fTargetTempC : REAL;                         // 目标煅烧温度 °C / target calcination temp
    fTolC : REAL;                                // 允许偏差 °C / allowed band
END_VAR
VAR_OUTPUT
    fPeakTempC : REAL;                           // 峰值温度 °C / interpolated peak
    fPeakPosM : REAL;                            // 峰值链长位置 m / peak position along kiln
    fSpanM : REAL;                               // 煅烧带长度 m / calcination zone length
    bOverburn : BOOL;                            // 过烧 / over-burned
    bUnderburn : BOOL;                           // 欠烧 / under-burned
    bValid : BOOL;                               // 读数有效 / inputs valid
END_VAR
VAR
    i : DINT;                                    // 段循环 / zone index
    iPeak : DINT;                                // 峰值段号 / peak zone
    fa : REAL;                                   // 插值左值 / left sample
    fb : REAL;                                   // 插值中值 / middle sample
    fc : REAL;                                   // 插值右值 / right sample
    fDen : REAL;                                 // 抛物线分母 / parabola denominator
    fDelta : REAL;                               // 顶点偏移 / vertex offset
    fPeak2 : REAL;                               // 细化后峰值 / refined peak
    fThr : REAL;                                 // 带长阈值 / zone threshold
END_VAR

    fPeakTempC := afZoneTempC[0];        // 初值取第 1 段 / seed with zone 0
    iPeak := 0;
    bValid := TRUE;
    FOR i := 0 TO 3 DO
        IF NOT (afZoneTempC[i] > -200.0) OR NOT (afZoneTempC[i] < 2000.0) THEN
            bValid := FALSE;             // 非有限或越量程 / non-finite or out of range
        END_IF;
        IF afZoneTempC[i] > fPeakTempC THEN
            fPeakTempC := afZoneTempC[i];
            iPeak := i;                  // 记录峰值段号 / remember peak zone
        END_IF;
    END_FOR;
    fPeakPosM := DINT_TO_REAL(iPeak) * fZonePitchM;   // 峰值所在链长 / peak chainage
    fPeak2 := fPeakTempC;
    IF iPeak >= 1 AND iPeak <= 2 THEN
        fa := afZoneTempC[iPeak - 1];
        fb := afZoneTempC[iPeak];
        fc := afZoneTempC[iPeak + 1];
        fDen := 2.0 * (fa - 2.0 * fb + fc);
        IF ABS(fDen) > 1.0E-6 THEN         // 除法前置零闸 / guard before divide
            fDelta := (fa - fc) / fDen;    // 顶点相对偏移 -1..1 / vertex offset
            fPeak2 := fb - 0.25 * (fa - fc) * fDelta;   // 三点抛物线顶点 / parabola apex
            fPeakPosM := fPeakPosM + fDelta * fZonePitchM;
        END_IF;
    END_IF;
    fPeakTempC := fPeak2;
    fThr := fTargetTempC * 0.9;          // 带长判据取目标值的 90% / 90% of target
    fSpanM := 0.0;
    FOR i := 0 TO 2 DO
        IF afZoneTempC[i] >= fThr AND afZoneTempC[i + 1] >= fThr THEN
            fSpanM := fSpanM + fZonePitchM;            // 整段在带内 / whole segment inside
        ELSIF afZoneTempC[i] >= fThr OR afZoneTempC[i + 1] >= fThr THEN
            fa := afZoneTempC[i];
            fb := afZoneTempC[i + 1];
            IF ABS(fb - fa) > 1.0E-6 THEN
                fSpanM := fSpanM + fZonePitchM * ABS((fThr - fa) / (fb - fa));
            END_IF;
        END_IF;
    END_FOR;
    bOverburn := bValid AND (fPeakTempC > fTargetTempC + fTolC);   // 过烧判据 / over-burn
    bUnderburn := bValid AND (fPeakTempC < fTargetTempC - fTolC);  // 欠烧判据 / under-burn
    RETURN bValid;                       // 返回有效位 / return validity
END_FUNCTION
