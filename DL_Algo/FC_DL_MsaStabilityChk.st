(* ============ DL_Algo / FC_DL_MsaStabilityChk ============
   功能：组均值时间漂移量与越控制限计数(只出漂移与计数，不出判异位图)
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：组均值 [mm]，漂移 [mm]，计数 [组]
   属主边界声明：判异规则与位图归 FB_DL_ShewhartRules 独占；本件只输出
        漂移量 fDrift 与越限组数 nOutCnt，不产任何判异位图，避免双属主
   漂移口径：fDrift = 末组均值 - 首组均值，符号保留(正=上漂，负=下漂)
   数组口径：定长 ARRAY[0..9]，边界用编译期常量 0 与 9，禁动态边界函数
   手算回代：组均值 10.02/10.04/10.05/10.06/10.07/10.09，UCL=10.06，LCL=9.94
        漂移 = 10.09 - 10.02 = 0.07 mm；越限组为 10.07 与 10.09 两组，
        10.06 恰等于 UCL 不算越限(严格大于判据)，故 nOutCnt = 2
   红线：R15 定长数组无 VLA 透传；R17 索引用 INT；R21 循环一律升序
   错误码：1301 非有限入参 / 1302 组数越域 / 1303 控制限序错
   ============================================================ *)
FUNCTION FC_DL_MsaStabilityChk : REAL
VAR_INPUT
    afMean : ARRAY[0..9] OF REAL;    // 各组均值序列 [mm] / group mean series
    nCount : INT := 2;               // 有效组数 [组] / number of valid groups
    fUcl   : REAL := 1.0;            // 上控制限 [mm] / upper control limit
    fLcl   : REAL := -1.0;           // 下控制限 [mm] / lower control limit
END_VAR
VAR_OUTPUT
    nOutCnt : INT;      // 越控制限组数 [组] / groups beyond control limits
    bOk     : BOOL;     // TRUE=结果可用 / TRUE when results usable
    bBad    : BOOL;     // TRUE=本拍故障 / TRUE when fault this scan
    eErr    : UDINT;    // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_ARR_LO : INT := 0;    // 数组下界编译期常量 [索引] / compile time lower index
    N_ARR_HI : INT := 9;    // 数组上界编译期常量 [索引] / compile time upper index
    N_USE_MIN : INT := 2;   // 漂移量至少需要两组 [组] / minimum groups for drift
END_VAR
VAR
    nI    : INT;     // 循环索引，升序 [索引] / ascending loop index
    nUse  : INT;     // 实际使用组数 [组] / groups actually used
    _fDrift : REAL;  // 漂移量 [mm] / drift amount
END_VAR
FC_DL_MsaStabilityChk := 0.0;    // 返回值预置安全零 / preset safe zero
nOutCnt := 0;                    // 计数出口安全值 / safe count
bOk := FALSE;                    // 可用标志预置 / preset usable flag
bBad := FALSE;                   // 故障标志预置 / preset fault flag
eErr := 16#0000_0000;            // 码字预置正常 / preset normal code
(* 组数闸：夹到 [N_USE_MIN, N_ARR_HI+1] 编译期常量区间 R17 *)
nUse := nCount;
IF nUse < N_USE_MIN THEN
    eErr := 16#0002_1302;    // 组数不足码 / insufficient groups code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
IF nUse > (N_ARR_HI + 1) THEN
    nUse := N_ARR_HI + 1;    // 上越界夹到 10 组 / clamp to ten groups
END_IF
(* 控制限序闸：上限必须大于下限，否则计数无意义 *)
IF (fUcl <> fUcl) OR ((fUcl - fUcl) <> 0.0)
   OR (fLcl <> fLcl) OR ((fLcl - fLcl) <> 0.0) THEN
    eErr := 16#0002_1301;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
IF NOT (fUcl > fLcl) THEN
    eErr := 16#0002_1303;    // 控制限序错码 / reversed control limits
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
(* 元素逐个非有限检查 + 越限计数，单趟升序循环完成 R21 *)
FOR nI := N_ARR_LO TO (nUse - 1) DO
    IF (afMean[nI] <> afMean[nI]) OR ((afMean[nI] - afMean[nI]) <> 0.0) THEN
        eErr := 16#0002_1301;    // 非有限入参码 / non-finite input code
        bBad := TRUE;            // 置故障标志 / set fault flag
        RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
    END_IF
    IF (afMean[nI] > fUcl) OR (afMean[nI] < fLcl) THEN
        nOutCnt := nOutCnt + 1;  // 越限组计数 / count out-of-limit group
    END_IF
END_FOR;
_fDrift := afMean[nUse - 1] - afMean[N_ARR_LO];    // 末组减首组 [mm] / drift
IF (_fDrift <> _fDrift) OR ((_fDrift - _fDrift) <> 0.0) THEN
    _fDrift := 0.0;          // 漂移非有限回安全值 / fall back to zero
    eErr := 16#0002_1301;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
bOk := TRUE;                             // 结果可用 / results usable
FC_DL_MsaStabilityChk := _fDrift;        // 统一出口返回漂移 / single exit drift
END_FUNCTION
