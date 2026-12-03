(* ============================================================
   DL_Motion / FC_DL_AssemblyTiltFromTorqueCalc
   功能：轴孔装配由双轴力矩反算倾角修正量与倾角限判定
   版本：v1.0.0   日期：2026-11-29   轮次：R96
   依赖：仅 IEC 61131-3 标准，零跨件引用
   单位：力矩 [N*m]，角刚度 [N*m/rad]，倾角 [deg]
   模型：小角近似 theta = M / K_rot，K_rot 为绕该轴的接触角刚度
         小角近似误差声明：sin(t) 与 t 的相对偏差约 t^2/6；
         t=5 deg=0.0873 rad 时偏差 1.27e-3 即 0.13%，故本件适用范围
         写死为 |theta| <= 5 deg，超出范围只报越限不改用精确式
   手算回代：Mx=2.0 N*m，My=-1.0 N*m，K_rot=50 N*m/rad
             theta_x = 2/50 = 0.04 rad = 2.292 deg
             theta_y = -1/50 = -0.02 rad = -1.146 deg
             合成 |theta| = 2.562 deg <= 5 deg → bOverTilt = FALSE
   红线：R19 非有限双判 + 故障时两个倾角出口写 0.0；R4 除零由 K_rot>0 闸前置
   错误码：1201 非有限入参 / 1202 组态域越界 / 1203 倾角越限(信息级)
   ============================================================ *)
FUNCTION FC_DL_AssemblyTiltFromTorqueCalc : BOOL
VAR_INPUT
    fTorqueX   : REAL := 0.0;    // 绕 X 轴力矩 [N*m] / torque about the x axis
    fTorqueY   : REAL := 0.0;    // 绕 Y 轴力矩 [N*m] / torque about the y axis
    fRotStiff  : REAL := 50.0;   // 接触角刚度 [N*m/rad] / rotary contact stiffness
    fTiltMax   : REAL := 5.0;    // 允许倾角上限 [deg] / allowed tilt limit
END_VAR
VAR_OUTPUT
    fTiltX    : REAL;    // X 向倾角修正量 [deg] / tilt correction about x
    fTiltY    : REAL;    // Y 向倾角修正量 [deg] / tilt correction about y
    fTiltMag  : REAL;    // 合成倾角幅值 [deg] / resultant tilt magnitude
    bOverTilt : BOOL;    // TRUE=合成倾角越限 / TRUE when tilt over limit
    bOk       : BOOL;    // TRUE=结果可用 / TRUE when result usable
    bBad      : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    eErr      : UDINT;   // 信息/故障码，0=正常 / status code, zero is normal
END_VAR
VAR CONSTANT
    K_RAD_TO_DEG : REAL := 57.29577951;    // 弧度转角度的常数 180/pi / radians to degrees
END_VAR
VAR
    _fRadX : REAL;    // X 向倾角 [rad] / tilt about x in radians
    _fRadY : REAL;    // Y 向倾角 [rad] / tilt about y in radians
    _fDegX : REAL;    // X 向倾角 [deg] / tilt about x in degrees
    _fDegY : REAL;    // Y 向倾角 [deg] / tilt about y in degrees
END_VAR

FC_DL_AssemblyTiltFromTorqueCalc := FALSE;    // 返回值预置安全值 / preset safe FALSE
fTiltX := 0.0;                                // X 向出口安全值 / safe tilt x
fTiltY := 0.0;                                // Y 向出口安全值 / safe tilt y
fTiltMag := 0.0;                              // 合成出口安全值 / safe magnitude
bOverTilt := TRUE;                            // 默认按越限封锁 / default to over-limit block
bOk := FALSE;                                 // 结果可用标志预置 / preset usable FALSE
bBad := FALSE;                                // 本拍故障标志预置 / preset fault FALSE
eErr := 16#0000_0000;                         // 状态码预置正常 / preset normal code

(* 非有限闸：NaN 自反 + Inf 差值双判，判据取原始入参 R19 *)
IF (fTorqueX <> fTorqueX) OR ((fTorqueX - fTorqueX) <> 0.0)
   OR (fTorqueY <> fTorqueY) OR ((fTorqueY - fTorqueY) <> 0.0)
   OR (fRotStiff <> fRotStiff) OR ((fRotStiff - fRotStiff) <> 0.0)
   OR (fTiltMax <> fTiltMax) OR ((fTiltMax - fTiltMax) <> 0.0) THEN
    eErr := 16#0004_1201;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 两个倾角出口保持 0.0 / keep zero tilt outputs
END_IF

(* 组态域闸：角刚度为正防除零，倾角上限在适用范围 0..5 deg 内 *)
IF (fRotStiff <= 0.0) OR NOT (fTiltMax > 0.0) OR (fTiltMax > 5.0) THEN
    eErr := 16#0004_1202;    // 组态域越界码 / configuration domain code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 两个倾角出口保持 0.0 / keep zero tilt outputs
END_IF

_fRadX := fTorqueX / fRotStiff;               // 小角近似 [rad] / small angle model
_fRadY := fTorqueY / fRotStiff;               // 小角近似 [rad] / small angle model
_fDegX := _fRadX * K_RAD_TO_DEG;              // 转为角度 [deg] / convert to degrees
_fDegY := _fRadY * K_RAD_TO_DEG;              // 转为角度 [deg] / convert to degrees

IF (_fDegX <> _fDegX) OR ((_fDegX - _fDegX) <> 0.0)
   OR (_fDegY <> _fDegY) OR ((_fDegY - _fDegY) <> 0.0) THEN
    eErr := 16#0004_1201;    // 换算结果非有限码 / non-finite converted value
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 两个倾角出口保持 0.0 / keep zero tilt outputs
END_IF

(* 倾角限判定：判据与出口同源于原始力矩换算值 R24 *)
fTiltX := _fDegX;                             // 统一出口 X 向赋值 / single exit tilt x
fTiltY := _fDegY;                             // 统一出口 Y 向赋值 / single exit tilt y
fTiltMag := SQRT(_fDegX * _fDegX + _fDegY * _fDegY);    // 合成幅值 [deg] / magnitude
IF (fTiltMag <> fTiltMag) OR ((fTiltMag - fTiltMag) <> 0.0) THEN
    fTiltMag := 0.0;                          // 合成非有限回安全值 / fall back to zero
    eErr := 16#0004_1201;                     // 非有限入参码 / non-finite code
    bBad := TRUE;                             // 置本拍故障 / set fault flag
    RETURN;
END_IF

IF fTiltMag > fTiltMax THEN
    bOverTilt := TRUE;                        // 越限保持封锁 / keep over-limit block
    eErr := 16#0004_1203;                     // 倾角越限信息码 / tilt over-limit info
ELSE
    bOverTilt := FALSE;                       // 限内放行 / release inside limit
END_IF

bOk := TRUE;                                  // 结果可用 / result usable
FC_DL_AssemblyTiltFromTorqueCalc := NOT bOverTilt;    // 返回限内可用 / return inside-limit

END_FUNCTION
