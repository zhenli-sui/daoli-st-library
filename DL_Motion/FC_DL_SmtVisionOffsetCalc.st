(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmtVisionOffsetCalc
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 视觉对中偏差到 XYθ 贴装补偿量。先把像素偏差按标定换算成毫米，
 *                         再按元件旋转角把偏差旋进机床坐标系，最后叠加"旋转中心偏心"
 *                         引起的附加平移，输出补偿平移量与反向补偿角。
 *                         工艺背景：贴片头旋转对中后，元件在相机里的偏差已在元件坐标系内，
 *                         必须旋回机床坐标系才能给 XY 平台；若旋转中心不在吸嘴轴线上，
 *                         每转一次还会额外平移一个偏心量，漏掉就把元件贴偏半个焊盘。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 像素标定 [px/mm] ｜ 像素偏差 [px] ｜ 毫米偏差 [mm]
 *                         旋转角 [°] 与 [rad] 双写 ｜ 旋转中心偏心 [mm]
 *                         补偿平移 [mm] ｜ 补偿角 [°]
 * 手算算例 (Example)    : 标定 40 px/mm，dx 20 px，dy -12 px，θ 15°，旋转中心偏心 8.0 mm
 *                         ① 毫米偏差 dx = 20/40 = 0.500 mm，dy = -12/40 = -0.300 mm
 *                         ② 三角函数 cos15° = 0.96592583，sin15° = 0.25881905
 *                         ③ 旋转项 X = 0.500x0.96592583 - (-0.300)x0.25881905
 *                            = 0.48296292 + 0.07764572 = 0.56060864 mm
 *                         ④ 旋转项 Y = 0.500x0.25881905 + (-0.300)x0.96592583
 *                            = 0.12940952 - 0.28977775 = -0.16036823 mm
 *                         ⑤ 偏心附加平移 X = 8.0x(1-cos15°) = 8.0x0.03407417 = 0.27259336 mm
 *                            偏心附加平移 Y = 8.0xsin15° = 8.0x0.25881905 = 2.07055240 mm
 *                         ⑥ 补偿 X = 0.56060864 + 0.27259336 = 0.83320200 mm
 *                            补偿 Y = -0.16036823 + 2.07055240 = 1.91018417 mm
 *                         ⑦ 补偿角 = -15.0°（反向补偿，供吸嘴回转用）
 * 错误码表 (Codes)      : 7861 信息级 补偿角超 ±180° 已归约
 *                         7862 信息级 补偿平移触上限已钳位
 *                         7863 故障级 入参非有限（NaN/±Inf）
 *                         7864 故障级 组态域越界（像素标定非正、角超 ±360°）
 *                         7865 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖入参 ∪ 中间量 ∪ 出口三集合并集，故障侧三个
 *                         模拟出口改写安全值；R22 意图量先算后统一过闸再单点写出口；
 *                         R23 头注 7 组数字已脚本复算；R4 除零由像素标定域闸前置保证；
 *                         R10 角度换算全用标准 *_TO_* 与常量乘除，无方言。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F2 族 4/10
 *============================================================================*)
FUNCTION FC_DL_SmtVisionOffsetCalc : BOOL
VAR_INPUT
    fPixPerMm    : REAL := 40.0;    // 相机标定 像素每毫米 [px/mm] / Camera calibration [pixels per mm]
    fDxPix       : REAL := 20.0;    // X 向像素偏差 [px] / X pixel deviation [px]
    fDyPix       : REAL := -12.0;   // Y 向像素偏差 [px] / Y pixel deviation [px]
    fThetaDeg    : REAL := 15.0;    // 元件旋转角 [°] / Component rotation angle [deg]
    fRotCenterMm : REAL := 8.00;    // 旋转中心偏心量 [mm] / Rotation centre eccentricity [mm]
END_VAR
VAR_OUTPUT
    fCompXMm      : REAL;   // X 向贴装补偿量 [mm] / X placement compensation [mm]
    fCompYMm      : REAL;   // Y 向贴装补偿量 [mm] / Y placement compensation [mm]
    fCompThetaDeg : REAL;   // 反向补偿角 [°] / Reverse compensation angle [deg]
    bValid        : BOOL;   // 结果可用 [-] / Result valid
    bFault        : BOOL;   // 本拍故障标志 [-] / Fault flag of this scan
    nErrCode      : INT;    // 故障/信息码 [-] / Fault or information code
END_VAR
VAR
    _fDxMm     : REAL := 0.0;   // X 毫米偏差 [mm] / X deviation in [mm]
    _fDyMm     : REAL := 0.0;   // Y 毫米偏差 [mm] / Y deviation in [mm]
    _fThetaRad : REAL := 0.0;   // 旋转角弧度值 [rad] / Rotation angle in [rad]
    _fCosT     : REAL := 1.0;   // 旋转角余弦 [-] / Cosine of the rotation angle
    _fSinT     : REAL := 0.0;   // 旋转角正弦 [-] / Sine of the rotation angle
    _fRotX     : REAL := 0.0;   // 旋转后 X 分量 [mm] / Rotated X component [mm]
    _fRotY     : REAL := 0.0;   // 旋转后 Y 分量 [mm] / Rotated Y component [mm]
    _fEccX     : REAL := 0.0;   // 偏心附加 X 平移 [mm] / Eccentricity X shift [mm]
    _fEccY     : REAL := 0.0;   // 偏心附加 Y 平移 [mm] / Eccentricity Y shift [mm]
    _fCompXTmp : REAL := 0.0;   // 补偿 X 意图量 [mm] / Compensation X intent [mm]
    _fCompYTmp : REAL := 0.0;   // 补偿 Y 意图量 [mm] / Compensation Y intent [mm]
    _fCompTTmp : REAL := 0.0;   // 补偿角意图量 [°] / Compensation angle intent [deg]
    _nCode     : INT  := 0;     // 内部码暂存 [-] / Internal code staging
    _bFin      : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom      : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin   : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCalc     : BOOL := FALSE; // 计算放行标志 [-] / Computation permission flag
END_VAR
VAR CONSTANT
    DL_VOC_DEG2RAD : REAL := 0.0174532925199433;    // 度到弧度换算 [rad/°] / Radians per degree
    DL_VOC_PIX_MIN : REAL := 1.0;                   // 像素标定下限 [px/mm] / Calibration lower bound
    DL_VOC_PIX_MAX : REAL := 2000.0;                // 像素标定上限 [px/mm] / Calibration upper bound
    DL_VOC_ANG_MAX : REAL := 360.0;                 // 旋转角绝对值上限 [°] / Absolute rotation angle ceiling
    DL_VOC_CEN_MAX : REAL := 50.0;                  // 旋转中心偏心上限 [mm] / Eccentricity ceiling
    DL_VOC_CP_MAX  : REAL := 20.0;                  // 补偿平移绝对值上限 [mm] / Absolute compensation ceiling
    DL_VOC_ONE     : REAL := 1.0;                   // 单位常量 [-] / Unity constant
END_VAR

(*--- 段 1｜出口预置：三个模拟出口取安全值（不补偿即安全侧） ------------------*)
fCompXMm      := 0.0;                               // 补偿 X 安全值 [mm] / Safe compensation X
fCompYMm      := 0.0;                               // 补偿 Y 安全值 [mm] / Safe compensation Y
fCompThetaDeg := 0.0;                               // 补偿角安全值 [°] / Safe compensation angle
bValid        := FALSE;                             // 可用标志预置无效 / Validity preset FALSE
bFault        := FALSE;                             // 故障标志预置 / Fault flag preset
nErrCode      := 0;                                 // 码值预置正常 / Code preset normal
_nCode        := 0;                                 // 内部码暂存清零 / Internal code staging cleared
_bCalc        := FALSE;                             // 计算默认不放行 / Computation defaults to blocked

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ------------------------*)
_bFin := (NOT ((fPixPerMm <> fPixPerMm) OR (fDxPix <> fDxPix) OR (fDyPix <> fDyPix)
            OR (fThetaDeg <> fThetaDeg) OR (fRotCenterMm <> fRotCenterMm)))
         AND (NOT (((fPixPerMm - fPixPerMm) <> (fPixPerMm - fPixPerMm))
                OR ((fDxPix - fDxPix) <> (fDxPix - fDxPix))
                OR ((fDyPix - fDyPix) <> (fDyPix - fDyPix))
                OR ((fThetaDeg - fThetaDeg) <> (fThetaDeg - fThetaDeg))
                OR ((fRotCenterMm - fRotCenterMm) <> (fRotCenterMm - fRotCenterMm))));

(*--- 段 3｜组态域闸：像素标定落域、角度不超 ±360°、偏心量非负且落域 ----------*)
_bDom := (fPixPerMm >= DL_VOC_PIX_MIN) AND (fPixPerMm <= DL_VOC_PIX_MAX)
         AND (ABS(fThetaDeg) <= DL_VOC_ANG_MAX)
         AND (fRotCenterMm >= 0.0) AND (fRotCenterMm <= DL_VOC_CEN_MAX);

(*--- 段 4｜意图量计算：像素→毫米 → 旋转变换 → 偏心附加 → 合成补偿 ------------*)
IF _bFin AND _bDom THEN
    _fDxMm := fDxPix / fPixPerMm;                   // 毫米偏差 [mm]，标定已过域闸
    _fDyMm := fDyPix / fPixPerMm;                   // 毫米偏差 [mm]
    _fThetaRad := fThetaDeg * DL_VOC_DEG2RAD;       // 弧度值 [rad] / Angle in radians
    _fCosT := COS(_fThetaRad);                      // 余弦 [-] / Cosine
    _fSinT := SIN(_fThetaRad);                      // 正弦 [-] / Sine
    (* 元件坐标系偏差旋回机床坐标系（正变换，非反向） *)
    _fRotX := _fDxMm * _fCosT - _fDyMm * _fSinT;    // 旋转后 X 分量 [mm] / Rotated X component
    _fRotY := _fDxMm * _fSinT + _fDyMm * _fCosT;    // 旋转后 Y 分量 [mm] / Rotated Y component
    (* 旋转中心偏心附加平移：绕偏心点转 θ 产生 (R(1-cosθ), R sinθ) *)
    _fEccX := fRotCenterMm * (DL_VOC_ONE - _fCosT); // 偏心附加 X 平移 [mm] / Eccentricity X shift
    _fEccY := fRotCenterMm * _fSinT;                // 偏心附加 Y 平移 [mm] / Eccentricity Y shift
    _fCompXTmp := _fRotX + _fEccX;                  // 补偿 X [mm] / Compensation X
    _fCompYTmp := _fRotY + _fEccY;                  // 补偿 Y [mm] / Compensation Y
    _fCompTTmp := -fThetaDeg;                       // 反向补偿角 [°] / Reverse compensation angle
    IF _fCompTTmp > 180.0 THEN
        _fCompTTmp := _fCompTTmp - DL_VOC_ANG_MAX;  // 归约到 (-180, 180] / Reduced into (-180, 180]
        _nCode := 7861;                             // 信息级：补偿角已归约 / Info: angle reduced
    ELSIF _fCompTTmp <= -180.0 THEN
        _fCompTTmp := _fCompTTmp + DL_VOC_ANG_MAX;  // 归约到 (-180, 180] / Reduced into (-180, 180]
        _nCode := 7861;                             // 信息级：补偿角已归约 / Info: angle reduced
    END_IF
    IF _fCompXTmp > DL_VOC_CP_MAX THEN
        _fCompXTmp := DL_VOC_CP_MAX;                // 补偿 X 上限钳位 / Compensation X capped
        _nCode := 7862;
    ELSIF _fCompXTmp < -DL_VOC_CP_MAX THEN
        _fCompXTmp := -DL_VOC_CP_MAX;               // 补偿 X 下限钳位 / Compensation X floored
        _nCode := 7862;
    END_IF
    IF _fCompYTmp > DL_VOC_CP_MAX THEN
        _fCompYTmp := DL_VOC_CP_MAX;                // 补偿 Y 上限钳位 / Compensation Y capped
        _nCode := 7862;
    ELSIF _fCompYTmp < -DL_VOC_CP_MAX THEN
        _fCompYTmp := -DL_VOC_CP_MAX;               // 补偿 Y 下限钳位 / Compensation Y floored
        _nCode := 7862;
    END_IF
    _bCalc := TRUE;                                 // 计算放行 / Computation released
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ------------------*)
_bOutFin := (NOT ((_fDxMm <> _fDxMm) OR (_fDyMm <> _fDyMm) OR (_fCosT <> _fCosT)
             OR (_fSinT <> _fSinT) OR (_fRotX <> _fRotX) OR (_fRotY <> _fRotY)
             OR (_fEccX <> _fEccX) OR (_fEccY <> _fEccY)
             OR (_fCompXTmp <> _fCompXTmp) OR (_fCompYTmp <> _fCompYTmp) OR (_fCompTTmp <> _fCompTTmp)))
            AND (NOT (((_fDxMm - _fDxMm) <> (_fDxMm - _fDxMm))
                   OR ((_fDyMm - _fDyMm) <> (_fDyMm - _fDyMm))
                   OR ((_fCosT - _fCosT) <> (_fCosT - _fCosT))
                   OR ((_fSinT - _fSinT) <> (_fSinT - _fSinT))
                   OR ((_fRotX - _fRotX) <> (_fRotX - _fRotX))
                   OR ((_fRotY - _fRotY) <> (_fRotY - _fRotY))
                   OR ((_fEccX - _fEccX) <> (_fEccX - _fEccX))
                   OR ((_fEccY - _fEccY) <> (_fEccY - _fEccY))
                   OR ((_fCompXTmp - _fCompXTmp) <> (_fCompXTmp - _fCompXTmp))
                   OR ((_fCompYTmp - _fCompYTmp) <> (_fCompYTmp - _fCompYTmp))
                   OR ((_fCompTTmp - _fCompTTmp) <> (_fCompTTmp - _fCompTTmp))));

(*--- 段 6｜唯一最终裁决与单点写出口（故障侧三个模拟出口改写安全值） ----------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    bFault := TRUE;
    IF NOT _bFin THEN
        nErrCode := 7863;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSE
        nErrCode := 7864;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    bValid        := FALSE;
    fCompXMm      := 0.0;                           // 补偿 X 改写安全值 / Compensation X rewritten to safe value
    fCompYMm      := 0.0;                           // 补偿 Y 改写安全值 / Compensation Y rewritten to safe value
    fCompThetaDeg := 0.0;                           // 补偿角改写安全值 / Compensation angle rewritten to safe value
ELSIF NOT _bOutFin THEN
    bFault   := TRUE;
    nErrCode := 7865;                               // 故障级：出口量非有限 / Fault: non-finite outlet
    bValid        := FALSE;
    fCompXMm      := 0.0;
    fCompYMm      := 0.0;
    fCompThetaDeg := 0.0;
ELSE
    fCompXMm      := _fCompXTmp;                    // 补偿 X 唯一写点 [mm] / Single write of compensation X
    fCompYMm      := _fCompYTmp;                    // 补偿 Y 唯一写点 [mm] / Single write of compensation Y
    fCompThetaDeg := _fCompTTmp;                    // 补偿角唯一写点 [°] / Single write of the compensation angle
    bValid        := _bCalc;
    nErrCode      := _nCode;
END_IF
FC_DL_SmtVisionOffsetCalc := bValid;                // 返回值与可用标志同源 / Return value shares the validity source
END_FUNCTION
