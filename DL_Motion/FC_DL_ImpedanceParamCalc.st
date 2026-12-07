(* ============================================================
   DL_Motion / FC_DL_ImpedanceParamCalc
   功能：由等效质量/固有频率/阻尼比反算目标刚度 k = m*w^2 与阻尼 c = 2*zeta*m*w
   版本：v1.0.0   日期：2026-11-29   轮次：R96
   依赖：仅 IEC 61131-3 标准，零跨件引用
   单位换算：SI 计算 k[N/m] = m[kg] * w^2[rad^2/s^2]；库内刚度输出 N/mm
             1 N/m = 0.001 N/mm，故除以常量 K_SI_PER_MM = 1000.0
             阻尼 c[N*s/m] 换算为 N/(mm/s) 同样除以 1000.0
   手算回代：m=4 kg，w=100 rad/s，zeta=0.7
             k = 4*100*100 = 40000 N/m = 40000/1000 = 40.0 N/mm
             c = 2*0.7*4*100 = 560 N*s/m = 560/1000 = 0.56 N/(mm/s)  量级合理
   红线：R19 非有限双判 + 故障时三项 REAL 出口全部写 0.0 安全值；
         R10 全部用标准 REAL 运算无构造式转换；R21 出口显式安全初值
   错误码：0A01 非有限入参 / 0A02 组态域越界 / 0A03 刚度触上限 / 0A04 阻尼触上限
   ============================================================ *)
FUNCTION FC_DL_ImpedanceParamCalc : BOOL
VAR_INPUT
    fMass     : REAL := 1.0;    // 等效质量 m [kg] / equivalent mass
    fOmegaN   : REAL := 10.0;   // 目标固有频率 w_n [rad/s] / natural frequency
    fZeta     : REAL := 0.7;    // 目标阻尼比 zeta [无量纲] / damping ratio
    fStiffMax : REAL := 100.0;  // 目标刚度上限 [N/mm] / stiffness upper limit
    fDampMax  : REAL := 5.0;    // 目标阻尼上限 [N/(mm/s)] / damping upper limit
END_VAR
VAR_OUTPUT
    fStiffOut : REAL;    // 目标刚度 k [N/mm] / target stiffness
    fDampOut  : REAL;    // 目标阻尼 c [N/(mm/s)] / target damping
    fOmegaUse : REAL;    // 实际参与计算的频率 [rad/s] / frequency used
    bClamped  : BOOL;    // TRUE=至少一项触上限 / TRUE when any limit reached
    eErr      : UDINT;   // 信息/故障码，0=正常 / status code, zero is normal
    bError    : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    bValid    : BOOL;    // TRUE=三项结果可用 / TRUE when all results usable
END_VAR
VAR CONSTANT
    K_SI_PER_MM : REAL := 1000.0;    // N/m 与 N/mm 换算系数 / newton per metre to per millimetre
END_VAR
VAR
    _fK : REAL;    // SI 单位刚度 [N/m] / stiffness in SI units
    _fC : REAL;    // SI 单位阻尼 [N*s/m] / damping in SI units
    _fW : REAL;    // 计算用角频率 [rad/s] / working angular frequency
END_VAR

fStiffOut := 0.0;               // 刚度出口安全值 / safe stiffness at exit
fDampOut := 0.0;                // 阻尼出口安全值 / safe damping at exit
fOmegaUse := 0.0;               // 频率出口安全值 / safe frequency at exit
bClamped := FALSE;              // 限幅标志预置 / preset clamp flag
bValid := FALSE;                // 结果可用标志预置 / preset valid FALSE
bError := FALSE;                // 故障标志预置 / preset fault FALSE
eErr := 16#0000_0000;           // 状态码预置正常 / preset normal code

(* 非有限闸：NaN 自反判 + Inf 差值判，判据取原始入参 R19 *)
IF (fMass <> fMass) OR ((fMass - fMass) <> 0.0)
   OR (fOmegaN <> fOmegaN) OR ((fOmegaN - fOmegaN) <> 0.0)
   OR (fZeta <> fZeta) OR ((fZeta - fZeta) <> 0.0) THEN
    eErr := 16#0004_0A01;    // 非有限入参码 / non-finite input code
    bError := TRUE;          // 置故障标志 / set fault flag
    RETURN;                  // 三项 REAL 出口保持 0.0 / keep zero outputs
END_IF

(* 组态域闸：质量与频率必须为正，阻尼比非负，两项上限必须为正有限量 *)
IF (fStiffMax <> fStiffMax) OR ((fStiffMax - fStiffMax) <> 0.0)
   OR (fDampMax <> fDampMax) OR ((fDampMax - fDampMax) <> 0.0)
   OR (fMass <= 0.0) OR (fOmegaN <= 0.0)
   OR (fZeta < 0.0) OR (fStiffMax <= 0.0) OR (fDampMax <= 0.0) THEN
    eErr := 16#0004_0A02;    // 组态域越界码 / configuration domain code
    bError := TRUE;          // 置故障标志 / set fault flag
    RETURN;                  // 三项 REAL 出口保持 0.0 / keep zero outputs
END_IF

_fW := fOmegaN;                       // 取固有频率 [rad/s] / take natural frequency
_fK := fMass * _fW * _fW;             // k = m*w^2 [N/m] / stiffness in SI units
_fC := 2.0 * fZeta * fMass * _fW;     // c = 2*zeta*m*w [N*s/m] / damping in SI units

_fK := _fK / K_SI_PER_MM;             // 换算为 N/mm / convert to newton per millimetre
_fC := _fC / K_SI_PER_MM;             // 换算为 N/(mm/s) / convert damping unit

(* 量级复检：换算后仍须有限，防极端入参下溢成 Inf R19 *)
IF (_fK <> _fK) OR ((_fK - _fK) <> 0.0) OR (_fK <= 0.0) THEN
    eErr := 16#0004_0A02;    // 换算结果非有限码 / converted value invalid
    bError := TRUE;          // 置故障标志 / set fault flag
    RETURN;                  // 三项 REAL 出口保持 0.0 / keep zero outputs
END_IF

IF _fK > fStiffMax THEN               // 刚度触上限 / stiffness above upper limit
    _fK := fStiffMax;                 // 钳到上限 / clamp to upper limit
    bClamped := TRUE;                 // 置限幅标志 / set clamp flag
    eErr := 16#0004_0A03;             // 刚度触上限信息码 / stiffness clamp info
END_IF
IF _fC > fDampMax THEN                // 阻尼触上限 / damping above upper limit
    _fC := fDampMax;                  // 钳到上限 / clamp to upper limit
    bClamped := TRUE;                 // 置限幅标志 / set clamp flag
    eErr := 16#0004_0A04;             // 阻尼触上限信息码 / damping clamp info
END_IF

fStiffOut := _fK;        // 统一出口刚度赋值 / single exit stiffness assignment
fDampOut := _fC;         // 统一出口阻尼赋值 / single exit damping assignment
fOmegaUse := _fW;        // 统一出口频率赋值 / single exit frequency assignment
bValid := TRUE;          // 结果可用 / results usable

FC_DL_ImpedanceParamCalc := bValid;    // 返回可用性 / return validity

END_FUNCTION
