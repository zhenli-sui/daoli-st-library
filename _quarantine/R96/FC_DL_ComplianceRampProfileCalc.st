(* ============================================================
   DL_Motion / FC_DL_ComplianceRampProfileCalc
   功能：柔顺力指令限斜率斜坡(f/s)，目标上下限夹取，输出到位/夹取双标志
   版本：v1.0.0   日期：2026-11-29   轮次：R96
   依赖：仅 IEC 61131-3 标准，零跨件引用
   单位：力 [N]，斜率 [N/s]，周期 [s]
   算法：每拍最大步进 = 斜率 * 周期；步进后夹取到 [下限, 上限] 包络
   手算回代：斜率 100 N/s，周期 0.01 s → 每拍 1.0 N
             上拍 0.0 N，目标 50 N → 本拍输出 1.0 N，未到位
             包络上限 30 N 时，第 31 拍起输出 30.0 N 并置 bClamped
             目标在该拍变为 50 N，但输出被夹 30 N，bInPos 恒 FALSE
   红线：R19 非有限双判 + 出口写安全值；R22 使能门在出口最后裁决；
         R4 组态域闸保证包络有序、斜率非负
   错误码：0E01 非有限入参 / 0E02 组态域越界 / 0E03 输出触包络
   ============================================================ *)
FUNCTION FC_DL_ComplianceRampProfileCalc : REAL
VAR_INPUT
    bEnable    : BOOL;    // TRUE=斜坡推进使能 / TRUE enables ramp advance
    fTarget    : REAL := 0.0;    // 目标力 [N] / target force command
    fPrev      : REAL := 0.0;    // 上一拍力指令 [N] / previous force command
    fRateMax   : REAL := 100.0;  // 允许最大斜率 [N/s] / maximum force rate
    fDtSec     : REAL := 0.01;   // 采样周期 [s] / sample period
    fHighLim   : REAL := 50.0;   // 包络上限 [N] / envelope upper limit
    fLowLim    : REAL := 0.0;    // 包络下限 [N] / envelope lower limit
    fInPosBand : REAL := 0.5;    // 到位判定带 [N] / in-position tolerance band
END_VAR
VAR_OUTPUT
    bInPos   : BOOL;    // TRUE=输出已进入目标带 / TRUE when within target band
    bClamped : BOOL;    // TRUE=输出触包络 / TRUE when envelope reached
    bOk      : BOOL;    // TRUE=结果可用 / TRUE when result usable
    bBad     : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    eErr     : UDINT;   // 信息/故障码，0=正常 / status code, zero is normal
END_VAR
VAR
    _fStepMax : REAL;    // 本拍最大步进 [N] / maximum step this scan
    _fDelta   : REAL;    // 目标与上拍的差 [N] / difference to target
    _fOut     : REAL;    // 限斜率后的输出 [N] / rate limited output
END_VAR

FC_DL_ComplianceRampProfileCalc := 0.0;    // 返回值预置安全零点 / preset safe zero
bInPos := FALSE;                           // 到位标志预置 / preset in-position FALSE
bClamped := FALSE;                         // 夹取标志预置 / preset clamp FALSE
bOk := FALSE;                              // 结果可用标志预置 / preset usable FALSE
bBad := FALSE;                             // 本拍故障标志预置 / preset fault FALSE
eErr := 16#0000_0000;                      // 状态码预置正常 / preset normal code

(* 非有限闸：NaN 自反 + Inf 差值双判，判据取原始入参 R19 *)
IF (fTarget <> fTarget) OR ((fTarget - fTarget) <> 0.0)
   OR (fPrev <> fPrev) OR ((fPrev - fPrev) <> 0.0)
   OR (fRateMax <> fRateMax) OR ((fRateMax - fRateMax) <> 0.0)
   OR (fDtSec <> fDtSec) OR ((fDtSec - fDtSec) <> 0.0)
   OR (fHighLim <> fHighLim) OR ((fHighLim - fHighLim) <> 0.0)
   OR (fLowLim <> fLowLim) OR ((fLowLim - fLowLim) <> 0.0) THEN
    eErr := 16#0004_0E01;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF

(* 组态域闸：周期为正防步进归零，斜率为正防死锁，包络有序 *)
IF (fDtSec <= 0.0) OR (fRateMax <= 0.0) OR (fInPosBand < 0.0)
   OR NOT (fHighLim > fLowLim) THEN
    eErr := 16#0004_0E02;    // 组态域越界码 / configuration domain code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF

(* 未使能：斜坡冻结为安全零并声明冻结语义，不推进 R22 *)
IF NOT bEnable THEN
    bOk := TRUE;             // 零输出可用 / zero output usable
    eErr := 16#0000_0000;    // 未使能为正常态 / disabled is normal
    RETURN;                  // 出口保持 0.0 / keep zero output
END_IF

_fStepMax := fRateMax * fDtSec;        // 本拍最大步进 [N] / maximum step
_fDelta := fTarget - fPrev;            // 到目标的差 [N] / difference to target
IF _fDelta > _fStepMax THEN            // 正向超步进 / positive overshoot
    _fDelta := _fStepMax;              // 钳到正向步进 / clamp positive step
ELSIF _fDelta < -_fStepMax THEN        // 反向超步进 / negative overshoot
    _fDelta := -_fStepMax;             // 钳到反向步进 / clamp negative step
END_IF

_fOut := fPrev + _fDelta;              // 限斜率输出 [N] / rate limited output
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> 0.0) THEN
    eErr := 16#0004_0E01;              // 步进结果非有限码 / non-finite result
    bBad := TRUE;                      // 置本拍故障 / set fault flag
    RETURN;                            // 出口保持 0.0 安全值 / keep safe zero
END_IF

(* 包络夹取在限斜率之后，触包络只置信息码不置故障 R24 *)
IF _fOut > fHighLim THEN
    _fOut := fHighLim;                 // 钳到上限 / clamp to upper limit
    bClamped := TRUE;                  // 置夹取标志 / set clamp flag
    eErr := 16#0004_0E03;              // 触包络信息码 / envelope reached info
ELSIF _fOut < fLowLim THEN
    _fOut := fLowLim;                  // 钳到下限 / clamp to lower limit
    bClamped := TRUE;                  // 置夹取标志 / set clamp flag
    eErr := 16#0004_0E03;              // 触包络信息码 / envelope reached info
END_IF

IF ABS(fTarget - _fOut) <= fInPosBand THEN    // 进入目标带 / within band
    bInPos := TRUE;                           // 置到位标志 / set in-position flag
END_IF

FC_DL_ComplianceRampProfileCalc := _fOut;    // 统一出口唯一裁定 / single final exit
bOk := TRUE;                                 // 输出可用 / output usable

END_FUNCTION
