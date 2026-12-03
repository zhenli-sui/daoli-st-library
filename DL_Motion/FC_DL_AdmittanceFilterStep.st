(* ============================================================
   DL_Motion / FC_DL_AdmittanceFilterStep
   功能：导纳一阶离散滤波步(力→速度)，dt 除零闸 + 首拍初始化标志
   版本：v1.0.0   日期：2026-11-29   轮次：R96
   依赖：仅 IEC 61131-3 标准，零跨件引用
   模型：m_d * dv/dt + c_d * v = F  一阶导纳
         后向欧拉离散：v_k = (m_d*v_k-1/dt + F) / (m_d/dt + c_d)
   单位：力 [N]，导纳质量 [kg]，导纳阻尼 [N*s/m]，周期 [s]，速度 SI 用 [m/s]
         出口速度换算为 [mm/s]，乘常量 K_MS_TO_MMS = 1000.0
   手算回代：F=50 N，dt=0.002 s，m_d=5 kg，c_d=300 N*s/m，v_prev=0
             a = 5/0.002 = 2500；den = 2500+300 = 2800
             v = 50/2800 = 0.017857 m/s = 17.86 mm/s  量级合理
   红线：R19 非有限双判、故障时速度出口写 0.0；R22 使能门不被后段覆盖；
         R4 分母闸 dt>0 且 (m_d/dt + c_d) > 0
   错误码：0B01 非有限入参 / 0B02 组态域越界 / 0B03 速度触限幅
   ============================================================ *)
FUNCTION FC_DL_AdmittanceFilterStep : REAL
VAR_INPUT
    bInit     : BOOL;    // TRUE=首拍，上拍速度作废清零 / TRUE on first scan, reset history
    bEnable   : BOOL;    // TRUE=导纳步使能 / TRUE enables the admittance step
    fForce    : REAL := 0.0;    // 接触力测量 [N] / measured contact force
    fVelPrev  : REAL := 0.0;    // 上一拍速度反馈 [mm/s] / previous velocity feedback
    fMass     : REAL := 1.0;    // 导纳质量 m_d [kg] / admittance mass
    fDamp     : REAL := 100.0;  // 导纳阻尼 c_d [N*s/m] / admittance damping
    fDtSec    : REAL := 0.001;  // 采样周期 [s] / sample period
    fVelMax   : REAL := 100.0;  // 速度限幅绝对值 [mm/s] / velocity limit
END_VAR
VAR_OUTPUT
    bOk      : BOOL;    // TRUE=速度可用 / TRUE when velocity usable
    bBad     : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    bClamped : BOOL;    // TRUE=速度触限幅 / TRUE when velocity clamped
    eErr     : UDINT;   // 信息/故障码，0=正常 / status code, zero is normal
END_VAR
VAR CONSTANT
    K_MS_TO_MMS : REAL := 1000.0;    // m/s 与 mm/s 换算系数 / metre per second to millimetre per second
END_VAR
VAR
    _fA      : REAL;    // m_d/dt 惯性系数 [kg/s] / inertia coefficient
    _fDen    : REAL;    // 分母 m_d/dt + c_d [kg/s] / denominator
    _fVelSi  : REAL;    // SI 单位速度 [m/s] / velocity in SI units
    _fVelPrevSi : REAL; // SI 单位上拍速度 [m/s] / previous velocity in SI units
    _fVel    : REAL;    // 换算后速度 [mm/s] / velocity in millimetre per second
END_VAR

FC_DL_AdmittanceFilterStep := 0.0;    // 返回值预置安全零点 / preset safe zero
bOk := FALSE;                         // 结果可用标志预置 / preset usable FALSE
bBad := FALSE;                        // 本拍故障标志预置 / preset fault FALSE
bClamped := FALSE;                    // 限幅标志预置 / preset clamp FALSE
eErr := 16#0000_0000;                 // 状态码预置正常 / preset normal code

(* 非有限闸：NaN 自反 + Inf 差值双判，判据取原始入参 R19 *)
IF (fForce <> fForce) OR ((fForce - fForce) <> 0.0)
   OR (fVelPrev <> fVelPrev) OR ((fVelPrev - fVelPrev) <> 0.0)
   OR (fMass <> fMass) OR ((fMass - fMass) <> 0.0)
   OR (fDamp <> fDamp) OR ((fDamp - fDamp) <> 0.0)
   OR (fDtSec <> fDtSec) OR ((fDtSec - fDtSec) <> 0.0)
   OR (fVelMax <> fVelMax) OR ((fVelMax - fVelMax) <> 0.0) THEN
    eErr := 16#0004_0B01;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF

(* 组态域闸：dt>0 防除零，m_d>0 且 c_d>=0 保证分母为正，限幅为正 *)
IF (fDtSec <= 0.0) OR (fMass <= 0.0) OR (fDamp < 0.0) OR (fVelMax <= 0.0) THEN
    eErr := 16#0004_0B02;    // 组态域越界码 / configuration domain code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF

(* 首拍初始化：上拍速度作废，等价于静止起步 R20/R21 *)
IF bInit THEN
    _fVelPrevSi := 0.0;                   // 首拍历史速度清零 / clear history velocity
ELSIF bEnable THEN
    _fVelPrevSi := fVelPrev / K_MS_TO_MMS;    // 使能时取上拍反馈换算 SI / convert feedback
ELSE
    _fVelPrevSi := 0.0;                   // 未使能状态量清零回安全初值 / clear to safe value
END_IF

(* 未使能：输出冻结为安全零，不做积分推进 R22 *)
IF NOT bEnable THEN
    bOk := TRUE;             // 零速可用 / zero velocity usable
    eErr := 16#0000_0000;    // 未使能属正常态 / disabled is a normal state
    RETURN;                  // 出口保持 0.0 / keep zero output
END_IF

_fA := fMass / fDtSec;                    // m_d/dt [kg/s] / inertia term
_fDen := _fA + fDamp;                     // 分母 [kg/s] / denominator
IF _fDen <= 0.0 THEN                      // 分母闸 R4 / denominator gate
    eErr := 16#0004_0B02;                 // 组态域越界码 / configuration domain code
    bBad := TRUE;                         // 置本拍故障 / set fault flag
    RETURN;                               // 出口保持 0.0 安全值 / keep safe zero
END_IF

_fVelSi := (_fA * _fVelPrevSi + fForce) / _fDen;    // 后向欧拉一步 / one Euler step
IF (_fVelSi <> _fVelSi) OR ((_fVelSi - _fVelSi) <> 0.0) THEN
    eErr := 16#0004_0B01;    // 步进结果非有限码 / non-finite step result
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF

_fVel := _fVelSi * K_MS_TO_MMS;           // 换算为 mm/s / convert to millimetre per second
IF _fVel > fVelMax THEN                   // 上触限 / clamp upper
    _fVel := fVelMax;                     // 钳到上限 / clamp to upper limit
    bClamped := TRUE;                     // 置限幅标志 / set clamp flag
    eErr := 16#0004_0B03;                 // 触限幅信息码 / limit reached info code
ELSIF _fVel < -fVelMax THEN               // 下触限 / clamp lower
    _fVel := -fVelMax;                    // 钳到下限 / clamp to lower limit
    bClamped := TRUE;                     // 置限幅标志 / set clamp flag
    eErr := 16#0004_0B03;                 // 触限幅信息码 / limit reached info code
END_IF

FC_DL_AdmittanceFilterStep := _fVel;    // 统一出口唯一裁定 / single final exit
bOk := TRUE;                            // 速度可用 / velocity usable

END_FUNCTION
