(* ============================================================
   DL_Motion / FC_DL_ImpedancePosCorrCalc
   功能：阻抗模型位置修正量 dx = (F_err - c*v_err) / k，k 下限闸 + 修正量限幅
   版本：v1.0.0   日期：2026-11-29   轮次：R96
   依赖：仅 IEC 61131-3 标准，零跨件引用
   单位：力 [N]，速度 [mm/s]，刚度 [N/mm]，阻尼 [N/(mm/s)]，修正量 [mm]
   手算回代：F_err=10 N，v_err=2 mm/s，c=0.5 N/(mm/s)，k=40 N/mm
             dx = (10 - 0.5*2) / 40 = 9/40 = 0.225 mm  量级合理
   红线：R19 非有限双判 + 判据与出口同源，故障写 0.0 安全值；
         R24 判据取未夹原始入参，不先夹量程再判；
         R4 除零由 fKMin > 0 组态闸前置保证
   错误码：0901 非有限入参 / 0902 组态域越界 / 0903 刚度取下限
           0904 修正量触限幅 / 0905 计算结果非有限
   ============================================================ *)
FUNCTION FC_DL_ImpedancePosCorrCalc : REAL
VAR_INPUT
    fForceErr : REAL := 0.0;    // 力误差 F_err [N] / force error in newton
    fVelErr   : REAL := 0.0;    // 速度误差 v_err [mm/s] / velocity error
    fStiff    : REAL := 1.0;    // 目标刚度 k [N/mm] / target stiffness
    fDamp     : REAL := 0.0;    // 目标阻尼 c [N/(mm/s)] / target damping
    fCorrMax  : REAL := 1.0;    // 修正量限幅绝对值 [mm] / correction limit
    fKMin     : REAL := 0.1;    // 刚度下限闸 [N/mm] / stiffness lower gate
END_VAR
VAR_OUTPUT
    bOk      : BOOL;    // TRUE=输出可用 / TRUE when output usable
    bBad     : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    bClamped : BOOL;    // TRUE=发生限幅或下限替换 / TRUE when clamped
    eErr     : UDINT;   // 信息/故障码，0=正常 / status code, zero is normal
END_VAR
VAR
    _fK    : REAL;    // 实际参与计算的刚度 [N/mm] / stiffness actually used
    _fNum  : REAL;    // 分子 F_err - c*v_err [N] / numerator in newton
    _fCorr : REAL;    // 未限幅修正量 [mm] / raw correction value
END_VAR

FC_DL_ImpedancePosCorrCalc := 0.0;    // 返回值预置安全零点 / preset safe zero
bOk := FALSE;                         // 结果可用标志预置无效 / preset usable FALSE
bBad := FALSE;                        // 本拍故障标志预置 / preset fault FALSE
bClamped := FALSE;                    // 限幅标志预置 / preset clamp FALSE
eErr := 16#0000_0000;                 // 状态码预置正常 / preset normal code

(* 非有限闸：NaN 用自反 x<>x，Inf 用 x-x<>0，判据全部取原始入参 R19/R24 *)
IF (fForceErr <> fForceErr) OR ((fForceErr - fForceErr) <> 0.0)
   OR (fVelErr <> fVelErr) OR ((fVelErr - fVelErr) <> 0.0)
   OR (fStiff <> fStiff) OR ((fStiff - fStiff) <> 0.0)
   OR (fDamp <> fDamp) OR ((fDamp - fDamp) <> 0.0) THEN
    eErr := 16#0004_0901;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero at exit
END_IF

(* 组态域闸：限幅与下限必须为正有限量，否则除法与夹取均无意义 *)
IF (fCorrMax <> fCorrMax) OR ((fCorrMax - fCorrMax) <> 0.0)
   OR (fKMin <> fKMin) OR ((fKMin - fKMin) <> 0.0)
   OR (fCorrMax <= 0.0) OR (fKMin <= 0.0) THEN
    eErr := 16#0004_0902;    // 组态域越界码 / configuration domain code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero at exit
END_IF

_fK := fStiff;               // 取刚度原值 / take stiffness raw value
IF _fK < fKMin THEN          // 刚度低于下限 / stiffness below lower gate
    _fK := fKMin;            // 按刚度下限计算 / use lower gate value
    eErr := 16#0004_0903;    // 刚度取下限信息码 / stiffness clamped info code
    bClamped := TRUE;        // 置限幅标志 / set clamp flag
END_IF

_fNum := fForceErr - fDamp * fVelErr;    // 分子力项 [N] / force numerator
_fCorr := _fNum / _fK;                   // 除零由 fKMin>0 保证 / division safe
IF (_fCorr <> _fCorr) OR ((_fCorr - _fCorr) <> 0.0) THEN
    eErr := 16#0004_0905;    // 结果非有限码 / non-finite result code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero at exit
END_IF

(* 修正量对称限幅，触限不改变可用性，只置信息码与限幅标志 *)
IF _fCorr > fCorrMax THEN
    _fCorr := fCorrMax;      // 上触限 / clamp upper
    bClamped := TRUE;        // 置限幅标志 / set clamp flag
    IF eErr = 16#0000_0000 THEN
        eErr := 16#0004_0904;    // 触限幅信息码 / limit reached info code
    END_IF
ELSIF _fCorr < -fCorrMax THEN
    _fCorr := -fCorrMax;     // 下触限 / clamp lower
    bClamped := TRUE;        // 置限幅标志 / set clamp flag
    IF eErr = 16#0000_0000 THEN
        eErr := 16#0004_0904;    // 触限幅信息码 / limit reached info code
    END_IF
END_IF

FC_DL_ImpedancePosCorrCalc := _fCorr;    // 统一出口唯一裁定 / single final exit
bOk := TRUE;                             // 输出可用 / output usable

END_FUNCTION
