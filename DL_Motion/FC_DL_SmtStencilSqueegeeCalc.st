(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmtStencilSqueegeeCalc
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 锡膏印刷刮刀压力/速度与开口面积比换算。由开口面积与孔壁高度
 *                         求面积比（面积/（周长 x 孔深）），按刮刀角度与速度求锡膏转移效率，
 *                         再乘钢网厚度得单孔锡膏体积，最后按行程数累加并给出刮刀压力。
 *                         工艺背景：面积比低于 0.66 的开口脱模率会断崖式下降，是细间距
 *                         印刷的第一道红线；刮刀速度与角度决定锡膏的滚动与充填状态，
 *                         速度越高转移效率越低。这两个量都必须在上机前算出来。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）；钢网厚度与效率系数由常量承担
 * 单位 (Units)          : 开口面积 [mm²] ｜ 孔壁高度 [mm] ｜ 刮刀角度 [°] ｜ 刮刀速度 [mm/s]
 *                         压力 [N] ｜ 锡膏体积 [mm³] ｜ 面积比 [-] ｜ 钢网厚度 [mm]
 *                         开口周长 [mm] ｜ 转移效率 [-] ｜ 印刷行程数 [次]
 * 手算算例 (Example)    : 开口 0.25 mm²（0.5x0.5 方孔），孔壁高 0.10 mm，刮刀 45°，
 *                         速度 25 mm/s，行程 1 次，钢网厚 0.12 mm
 *                         ① 方形开口等效边长 = sqrt(0.25) = 0.500 mm
 *                         ② 开口周长 = 4 x 0.500 = 2.000 mm
 *                         ③ 面积比 = 0.25/(2.000 x 0.10) = 0.25/0.200 = 1.250
 *                         ④ 转移效率 = 0.92 - 0.10x|45-45|/45 - 0.08x25/100
 *                            = 0.92 - 0.000 - 0.020 = 0.900
 *                         ⑤ 单孔锡膏体积 = 0.25 x 0.12 x 0.900 = 0.0270 mm³
 *                         ⑥ 行程 1 次 → 累计 0.0270 mm³
 *                         ⑦ 刮刀压力 = 8.0 + 0.4x25x(45/45) = 8.0 + 10.0 = 18.0 N
 *                         面积比 1.250 > 0.66 → 可脱模，不报面积比告警
 * 错误码表 (Codes)      : 7901 信息级 面积比低于 0.66 可脱模阈值
 *                         7902 信息级 刮刀角度越界已钳位
 *                         7903 故障级 入参非有限（NaN/±Inf）
 *                         7904 故障级 组态域越界（面积/孔壁/速度/行程数非正）
 *                         7905 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖入参 ∪ 中间量 ∪ 出口三集合并集，故障侧三个
 *                         模拟出口改写安全值；R22 意图量先算后统一过闸再单点写出口；
 *                         R23 头注 7 组数字已脚本复算；R4 三处除法分别由孔壁、速度、
 *                         面积的域闸前置判零。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F2 族 8/10
 *============================================================================*)
FUNCTION FC_DL_SmtStencilSqueegeeCalc : BOOL
VAR_INPUT
    fApertureAreaMm2 : REAL := 0.25;   // 单开口面积 [mm²] / Single aperture area [mm²]
    fApertureWallMm  : REAL := 0.10;   // 孔壁高度（钢网厚）[mm] / Aperture wall height, stencil thickness [mm]
    fSqueegeeDeg     : REAL := 45.0;   // 刮刀角度 [°] / Squeegee angle [deg]
    fSpeedMmS        : REAL := 25.0;   // 刮刀速度 [mm/s] / Squeegee speed [mm per s]
    nPrintStroke     : INT  := 1;      // 印刷行程数 [次] / Number of print strokes
END_VAR
VAR_OUTPUT
    fPressN      : REAL;   // 刮刀压力 [N] / Squeegee pressure [N]
    fPasteVolMm3 : REAL;   // 累计锡膏转移体积 [mm³] / Accumulated paste transfer volume [mm³]
    fAreaRatio   : REAL;   // 开口面积比 [-] / Aperture area ratio
    bValid       : BOOL;   // 结果可用 [-] / Result valid
    bFault       : BOOL;   // 本拍故障标志 [-] / Fault flag of this scan
    nErrCode     : INT;    // 故障/信息码 [-] / Fault or information code
END_VAR
VAR
    _fSideMm    : REAL := 0.0;   // 方形开口等效边长 [mm] / Equivalent square side [mm]
    _fPerimMm   : REAL := 0.0;   // 开口周长 [mm] / Aperture perimeter [mm]
    _fRatioTmp  : REAL := 0.0;   // 面积比意图量 [-] / Area ratio intent
    _fTransEff  : REAL := 1.0;   // 锡膏转移效率 [-] / Paste transfer efficiency
    _fVolOne    : REAL := 0.0;   // 单孔单行程体积 [mm³] / Volume per aperture per stroke [mm³]
    _fVolTmp    : REAL := 0.0;   // 累计体积意图量 [mm³] / Accumulated volume intent
    _fPressTmp  : REAL := 0.0;   // 刮刀压力意图量 [N] / Squeegee pressure intent
    _fAngleUse  : REAL := 45.0;  // 生效刮刀角度 [°] / Effective squeegee angle
    _nCode      : INT  := 0;     // 内部码暂存 [-] / Internal code staging
    _bFin       : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCalc      : BOOL := FALSE; // 计算放行标志 [-] / Computation permission flag
END_VAR
VAR CONSTANT
    DL_SSC_THK_MM  : REAL := 0.12;    // 本线钢网厚度 [mm] / Stencil thickness of this line [mm]
    DL_SSC_EFF0    : REAL := 0.92;    // 基准转移效率（45°、零速）[-] / Base transfer efficiency
    DL_SSC_KANG    : REAL := 0.10;    // 角度偏离敏感系数 [-] / Angle deviation sensitivity
    DL_SSC_KSPD    : REAL := 0.08;    // 速度敏感系数 [-] / Speed sensitivity
    DL_SSC_VREF    : REAL := 100.0;   // 速度基准 [mm/s] / Speed reference [mm/s]
    DL_SSC_ANG_REF : REAL := 45.0;    // 角度基准 [°] / Angle reference [deg]
    DL_SSC_ANG_LO  : REAL := 30.0;    // 刮刀角度下限 [°] / Squeegee angle lower bound
    DL_SSC_ANG_HI  : REAL := 75.0;    // 刮刀角度上限 [°] / Squeegee angle upper bound
    DL_SSC_AR_MIN  : REAL := 0.66;    // 可脱模面积比阈值 [-] / Printable area ratio threshold
    DL_SSC_P0      : REAL := 8.00;    // 基准刮刀压力 [N] / Base squeegee pressure [N]
    DL_SSC_KP      : REAL := 0.40;    // 速度-压力系数 [N/(mm/s)] / Speed-to-pressure factor
    DL_SSC_STRK_MX : INT  := 8;       // 行程数上限 [次] / Stroke count ceiling
    DL_SSC_S4      : REAL := 4.0;     // 方孔周长系数 [-] / Square perimeter factor
    DL_SSC_EPS     : REAL := 1.0E-6;  // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜出口预置：三个模拟出口取安全值（零压零膏） -----------------------*)
fPressN      := 0.0;                                // 压力安全值 [N] / Safe pressure
fPasteVolMm3 := 0.0;                                // 体积安全值 [mm³] / Safe paste volume
fAreaRatio   := 0.0;                                // 面积比安全值 [-] / Safe area ratio
bValid       := FALSE;                              // 可用标志预置无效 / Validity preset FALSE
bFault       := FALSE;                              // 故障标志预置 / Fault flag preset
nErrCode     := 0;                                  // 码值预置正常 / Code preset normal
_nCode       := 0;                                  // 内部码暂存清零 / Internal code staging cleared
_bCalc       := FALSE;                              // 计算默认不放行 / Computation defaults to blocked

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ------------------------*)
_bFin := (NOT ((fApertureAreaMm2 <> fApertureAreaMm2) OR (fApertureWallMm <> fApertureWallMm)
            OR (fSqueegeeDeg <> fSqueegeeDeg) OR (fSpeedMmS <> fSpeedMmS)))
         AND (NOT (((fApertureAreaMm2 - fApertureAreaMm2) <> (fApertureAreaMm2 - fApertureAreaMm2))
                OR ((fApertureWallMm - fApertureWallMm) <> (fApertureWallMm - fApertureWallMm))
                OR ((fSqueegeeDeg - fSqueegeeDeg) <> (fSqueegeeDeg - fSqueegeeDeg))
                OR ((fSpeedMmS - fSpeedMmS) <> (fSpeedMmS - fSpeedMmS))));

(*--- 段 3｜组态域闸：面积与孔壁为正、速度非负、角度在可信带、行程数在域 ------*)
_bDom := (fApertureAreaMm2 > DL_SSC_EPS) AND (fApertureWallMm > DL_SSC_EPS)
         AND (fSpeedMmS >= 0.0) AND (fSpeedMmS <= 300.0)
         AND (fSqueegeeDeg >= DL_SSC_ANG_LO) AND (fSqueegeeDeg <= DL_SSC_ANG_HI)
         AND (nPrintStroke >= 1) AND (nPrintStroke <= DL_SSC_STRK_MX);

(*--- 段 4｜意图量计算：周长 → 面积比 → 效率 → 体积 → 压力（不写出口，R22） ---*)
IF _bFin AND _bDom THEN
    _fSideMm  := SQRT(fApertureAreaMm2);            // 等效边长 [mm]，面积为正已闸
    _fPerimMm := DL_SSC_S4 * _fSideMm;              // 开口周长 [mm] / Aperture perimeter
    _fAngleUse := fSqueegeeDeg;                     // 角度取原值 / Angle as-is
    IF _fAngleUse > DL_SSC_ANG_HI THEN
        _fAngleUse := DL_SSC_ANG_HI;                // 角度上限钳位 / Angle clamped to the upper bound
        _nCode := 7902;
    ELSIF _fAngleUse < DL_SSC_ANG_LO THEN
        _fAngleUse := DL_SSC_ANG_LO;                // 角度下限钳位 / Angle clamped to the lower bound
        _nCode := 7902;
    END_IF
    _fRatioTmp := fApertureAreaMm2 / (_fPerimMm * fApertureWallMm);   // 面积比 [-]，分母已判非零
    _fTransEff := DL_SSC_EFF0
                  - DL_SSC_KANG * ABS(_fAngleUse - DL_SSC_ANG_REF) / DL_SSC_ANG_REF
                  - DL_SSC_KSPD * fSpeedMmS / DL_SSC_VREF;            // 转移效率 [-]
    IF _fTransEff < 0.0 THEN
        _fTransEff := 0.0;                          // 效率物理下界 / Physical efficiency floor
    END_IF
    IF _fTransEff > 1.0 THEN
        _fTransEff := 1.0;                          // 效率物理上界 / Physical efficiency ceiling
    END_IF
    _fVolOne   := fApertureAreaMm2 * DL_SSC_THK_MM * _fTransEff;      // 单孔单行程体积 [mm³]
    _fVolTmp   := _fVolOne * INT_TO_REAL(nPrintStroke);               // 累计体积 [mm³]
    _fPressTmp := DL_SSC_P0 + DL_SSC_KP * fSpeedMmS * (DL_SSC_ANG_REF / _fAngleUse);  // 压力 [N]，角度已判非零
    IF _fRatioTmp < DL_SSC_AR_MIN THEN
        _nCode := 7901;                             // 信息级：面积比偏低 / Info: area ratio below the threshold
    END_IF
    _bCalc := TRUE;                                 // 计算放行 / Computation released
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ------------------*)
_bOutFin := (NOT ((_fSideMm <> _fSideMm) OR (_fPerimMm <> _fPerimMm) OR (_fRatioTmp <> _fRatioTmp)
             OR (_fTransEff <> _fTransEff) OR (_fVolOne <> _fVolOne)
             OR (_fVolTmp <> _fVolTmp) OR (_fPressTmp <> _fPressTmp)))
            AND (NOT (((_fSideMm - _fSideMm) <> (_fSideMm - _fSideMm))
                   OR ((_fPerimMm - _fPerimMm) <> (_fPerimMm - _fPerimMm))
                   OR ((_fRatioTmp - _fRatioTmp) <> (_fRatioTmp - _fRatioTmp))
                   OR ((_fTransEff - _fTransEff) <> (_fTransEff - _fTransEff))
                   OR ((_fVolOne - _fVolOne) <> (_fVolOne - _fVolOne))
                   OR ((_fVolTmp - _fVolTmp) <> (_fVolTmp - _fVolTmp))
                   OR ((_fPressTmp - _fPressTmp) <> (_fPressTmp - _fPressTmp))));

(*--- 段 6｜唯一最终裁决与单点写出口（故障侧三个模拟出口改写安全值） ----------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    bFault := TRUE;
    IF NOT _bFin THEN
        nErrCode := 7903;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSE
        nErrCode := 7904;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    bValid       := FALSE;
    fPressN      := 0.0;                            // 压力改写安全值 / Pressure rewritten to safe value
    fPasteVolMm3 := 0.0;                            // 体积改写安全值 / Volume rewritten to safe value
    fAreaRatio   := 0.0;                            // 面积比改写安全值 / Area ratio rewritten to safe value
ELSIF NOT _bOutFin THEN
    bFault   := TRUE;
    nErrCode := 7905;                               // 故障级：出口量非有限 / Fault: non-finite outlet
    bValid       := FALSE;
    fPressN      := 0.0;
    fPasteVolMm3 := 0.0;
    fAreaRatio   := 0.0;
ELSE
    fPressN      := _fPressTmp;                     // 压力唯一写点 [N] / Single write of the pressure
    fPasteVolMm3 := _fVolTmp;                       // 体积唯一写点 [mm³] / Single write of the paste volume
    fAreaRatio   := _fRatioTmp;                     // 面积比唯一写点 [-] / Single write of the area ratio
    bValid       := _bCalc;
    nErrCode     := _nCode;
END_IF
FC_DL_SmtStencilSqueegeeCalc := bValid;             // 返回值与可用标志同源 / Return value shares the validity source
END_FUNCTION
