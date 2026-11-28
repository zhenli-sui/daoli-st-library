(* ============================================================
   DL_Motion / FC_DL_ContactStiffnessEstCalc
   功能：接触刚度在线估计 k = dF/dx，最小位移闸防除零 + 样本数门限 + 离散点剔除
   版本：v1.0.0   日期：2026-11-29   轮次：R96
   依赖：仅 IEC 61131-3 标准，零跨件引用
   单位：力 [N]，位移 [mm]，刚度 [N/mm]
   手算回代：F 由 2.0 N 升到 6.0 N，x 由 0.10 mm 升到 0.30 mm
             dF = 4.0 N，dx = 0.20 mm，k = 20.0 N/mm
             若 dx = 0.005 mm < 最小位移闸 0.01 mm → 本拍拒算并保持上拍估计
   红线：R19 非有限双判 + 出口写安全值；R24 判据取未夹原始入参；
         R4 除零由位移闸前置保证；R20 拒算拍估计值不被污染
   错误码：0D01 非有限入参 / 0D02 组态域越界 / 0D03 位移不足拒算
           0D04 估计值越界按离散点剔除 / 0D05 样本数不足以输出估计
   ============================================================ *)
FUNCTION FC_DL_ContactStiffnessEstCalc : REAL
VAR_INPUT
    bReset      : BOOL;    // TRUE=样本清零 / TRUE clears the sample window
    fForcePrev  : REAL := 0.0;    // 上一采样点力 [N] / previous sample force
    fPosPrev    : REAL := 0.0;    // 上一采样点位移 [mm] / previous sample position
    fForceNow   : REAL := 0.0;    // 本采样点力 [N] / current sample force
    fPosNow     : REAL := 0.0;    // 本采样点位移 [mm] / current sample position
    fMinDeltaX  : REAL := 0.01;   // 最小有效位移增量 [mm] / minimum useful stroke
    fStiffMin   : REAL := 0.1;    // 刚度合理下限 [N/mm] / stiffness lower bound
    fStiffMax   : REAL := 1000.0; // 刚度合理上限 [N/mm] / stiffness upper bound
    fStiffPrev  : REAL := 0.0;    // 上一拍有效估计 [N/mm] / previous valid estimate
    nSamplePrev : INT := 0;       // 上一拍有效样本数 [点] / previous valid sample count
    nSampleNeed : INT := 3;       // 输出所需最小样本数 [点] / samples needed to publish
END_VAR
VAR_OUTPUT
    fStiff   : REAL;    // 刚度估计输出 [N/mm] / stiffness estimate
    nSample  : INT;     // 有效样本累计数 [点] / valid sample count
    bOutlier : BOOL;    // TRUE=本点按离散点剔除 / TRUE when this point is rejected
    bOk      : BOOL;    // TRUE=估计值可用 / TRUE when estimate usable
    bBad     : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    eErr     : UDINT;   // 信息/故障码，0=正常 / status code, zero is normal
END_VAR
VAR
    _fDf     : REAL;    // 力增量 dF [N] / force increment
    _fDx     : REAL;    // 位移增量 dx [mm] / stroke increment
    _fK      : REAL;    // 本点刚度 [N/mm] / point stiffness
    _fStiff  : REAL;    // 对外估计值 [N/mm] / published estimate
    _nSample : INT;     // 对外样本数 [点] / published sample count
END_VAR

FC_DL_ContactStiffnessEstCalc := 0.0;    // 返回值预置安全零点 / preset safe zero
fStiff := 0.0;                           // 刚度出口安全值 / safe stiffness
nSample := 0;                            // 样本数出口安全值 / safe sample count
bOutlier := FALSE;                       // 离散点标志预置 / preset outlier FALSE
bOk := FALSE;                            // 结果可用标志预置 / preset usable FALSE
bBad := FALSE;                           // 本拍故障标志预置 / preset fault FALSE
eErr := 16#0000_0000;                    // 状态码预置正常 / preset normal code

(* 非有限闸：全部 REAL 入参逐个双判，判据取原始值 R19/R24 *)
IF (fForcePrev <> fForcePrev) OR ((fForcePrev - fForcePrev) <> 0.0)
   OR (fPosPrev <> fPosPrev) OR ((fPosPrev - fPosPrev) <> 0.0)
   OR (fForceNow <> fForceNow) OR ((fForceNow - fForceNow) <> 0.0)
   OR (fPosNow <> fPosNow) OR ((fPosNow - fPosNow) <> 0.0)
   OR (fStiffPrev <> fStiffPrev) OR ((fStiffPrev - fStiffPrev) <> 0.0) THEN
    eErr := 16#0004_0D01;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF

(* 组态域闸：位移闸为正，刚度上下限有序且为正，样本门限非负 *)
IF (fMinDeltaX <> fMinDeltaX) OR ((fMinDeltaX - fMinDeltaX) <> 0.0)
   OR (fMinDeltaX <= 0.0) OR (fStiffMin <= 0.0)
   OR NOT (fStiffMax > fStiffMin) OR (nSampleNeed < 1) THEN
    eErr := 16#0004_0D02;    // 组态域越界码 / configuration domain code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF

_nSample := nSamplePrev;                 // 继承上拍样本数 / inherit sample count
IF bReset THEN
    _nSample := 0;                       // 复位样本窗 / clear the sample window
END_IF
_fStiff := fStiffPrev;                   // 继承上拍有效估计 / inherit last estimate
IF bReset THEN
    _fStiff := 0.0;                      // 复位时估计清零回安全初值 / clear estimate
END_IF

_fDf := fForceNow - fForcePrev;          // 力增量 [N] / force increment
_fDx := fPosNow - fPosPrev;              // 位移增量 [mm] / stroke increment

(* 位移闸：|dx| 小于最小有效位移时本拍拒算，保持上拍估计 R20 *)
IF ABS(_fDx) < fMinDeltaX THEN
    eErr := 16#0004_0D03;                // 位移不足拒算信息码 / insufficient stroke
    fStiff := _fStiff;                   // 保持上拍估计 / keep previous estimate
    nSample := _nSample;                 // 样本数不变 / sample count unchanged
    bOk := (_nSample >= nSampleNeed);    // 已攒够样本才可用 / usable once enough samples
    FC_DL_ContactStiffnessEstCalc := _fStiff;    // 返回保持值 / return held estimate
    RETURN;
END_IF

_fK := _fDf / _fDx;                      // 除以非零位移 / divide by gated stroke
IF (_fK <> _fK) OR ((_fK - _fK) <> 0.0) THEN
    eErr := 16#0004_0D01;                // 本点结果非有限码 / non-finite point result
    bBad := TRUE;                        // 置本拍故障 / set fault flag
    RETURN;                              // 出口保持 0.0 安全值 / keep safe zero
END_IF

(* 离散点剔除：越出合理刚度带的本点不参与估计，也不增样本数 *)
IF (_fK < fStiffMin) OR (_fK > fStiffMax) THEN
    eErr := 16#0004_0D04;                // 离散点剔除信息码 / outlier rejected
    bOutlier := TRUE;                    // 置离散点标志 / set outlier flag
    fStiff := _fStiff;                   // 保持上拍估计 / keep previous estimate
    nSample := _nSample;                 // 样本数不变 / sample count unchanged
    bOk := (_nSample >= nSampleNeed);    // 已攒够样本才可用 / usable once enough samples
    FC_DL_ContactStiffnessEstCalc := _fStiff;    // 返回保持值 / return held estimate
    RETURN;
END_IF

(* 有效点：一阶递归平均并入估计，样本数 +1 *)
IF _nSample = 0 THEN
    _fStiff := _fK;                      // 首点直接采纳 / first point taken directly
ELSE
    _fStiff := 0.7 * _fStiff + 0.3 * _fK;    // 递归平均抑制噪声 / recursive averaging
END_IF
IF _nSample < 32767 THEN
    _nSample := _nSample + 1;            // 有效样本自增 / counted increment
END_IF

fStiff := _fStiff;                       // 统一出口刚度赋值 / single exit stiffness
nSample := _nSample;                     // 统一出口样本赋值 / single exit count
bOk := (_nSample >= nSampleNeed);        // 门限到了才宣称可用 / publish after threshold
IF NOT bOk THEN
    eErr := 16#0004_0D05;                // 样本不足信息码 / not enough samples yet
END_IF
FC_DL_ContactStiffnessEstCalc := _fStiff;    // 返回估计值 / return estimate

END_FUNCTION
