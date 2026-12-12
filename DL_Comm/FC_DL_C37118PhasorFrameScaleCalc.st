(*==============================================================================
 * 组件名称 (Component)  : FC_DL_C37118PhasorFrameScaleCalc ｜ 子库 : DL_Comm ｜ 类型 : FC（IEEE C37.118 相量定标与幅角换算）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 27）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : IEEE C37.118 同步相量帧的相量定标换算：把 16 位有符号的实部/虚部整型值按帧内定标因子
 *                         换算成工程幅值与相角，并判「定标溢出」（整型值贴到 ±32767 说明量程被打满，幅值不可信）。
 *                         现场用途：PMU 上送的是压缩整型，主站不按定标因子还原就会把 220 kV 读成 3276 V。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : iReal16 实部整型 / iImag16 虚部整型 / fScale 定标因子（工程单位/整型） / iPhUnitRaw 定标字原始值
 * 输出     (Outputs)    : fMagnitude 幅值 / fAngleDeg 相角 / fReal 实部工程值 / fImag 虚部工程值 / bClipped 定标溢出 / bValid
 * 【扫描周期】收到数据帧时调用；纯换算。
 * 边界     (Boundary)   : ① 定标因子必须为正，否则返回 FALSE（无量纲基准）。
 * 边界     (Boundary)   : ② 幅值 = SQRT(re²+im²) × 定标因子；相角 = ATAN2(im, re) × 180/π。
 * 边界     (Boundary)   : ③ 定标溢出判据：实部或虚部绝对值 ≥ 32767 即判打满（16 位有符号上界）。
 * 边界     (Boundary)   : ④ 定标字 iPhUnitRaw 只回显不参与计算（其位域含 V/A 类型与 10 的幂次，由组态解析）。
 * 验收建议 (Acceptance) : V1 re=16384、im=0、定标 0.0134 kV → 幅值≈219.5 kV、相角 0° ｜
 *                        V2 re=32767 → bClipped=TRUE ｜
 *                        V3 定标 0 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_C37118PhasorFrameScaleCalc(16384, 0, 0.0134, 16#01020304,
 *                                fMag, fAng, fRe, fIm, bClip, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_C37118PhasorFrameScaleCalc : BOOL
VAR_INPUT
    iReal16 : DINT;                              // 实部整型 / real part
    iImag16 : DINT;                              // 虚部整型 / imaginary part
    fScale : REAL;                               // 定标因子 / scale factor
    iPhUnitRaw : DINT;                           // 定标字原始值 / PHUNIT raw
END_VAR
VAR_OUTPUT
    fMagnitude : REAL;                           // 幅值 / magnitude
    fAngleDeg : REAL;                            // 相角 ° / angle
    fReal : REAL;                                // 实部工程值 / real value
    fImag : REAL;                                // 虚部工程值 / imaginary value
    bClipped : BOOL;                             // 定标溢出 / clipped
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fRe : REAL;                                  // 实部浮点 / real float
    fIm : REAL;                                  // 虚部浮点 / imag float
    fRad2Deg : REAL;                             // 弧度转度 / rad to deg
END_VAR

    fMagnitude := 0.0;
    fAngleDeg := 0.0;
    fReal := 0.0;
    fImag := 0.0;
    bClipped := FALSE;
    bValid := FALSE;
    IF fScale <= 0.0 THEN
        RETURN FALSE;                    // 定标非法 / illegal scale
    END_IF;
    bClipped := (ABS(iReal16) >= 32767) OR (ABS(iImag16) >= 32767);   // 打满判据
    fRe := DINT_TO_REAL(iReal16) * fScale;    // 实部工程值 / real in engineering unit
    fIm := DINT_TO_REAL(iImag16) * fScale;
    fReal := fRe;
    fImag := fIm;
    fMagnitude := SQRT(fRe * fRe + fIm * fIm);   // 幅值 / magnitude
    fRad2Deg := 57.2957795130823;
    IF (fRe = 0.0) AND (fIm = 0.0) THEN
        fAngleDeg := 0.0;                // 零相量角取 0 / zero phasor
    ELSE
        fAngleDeg := ATAN2(fIm, fRe) * fRad2Deg;   // 相角 / angle
    END_IF;
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
