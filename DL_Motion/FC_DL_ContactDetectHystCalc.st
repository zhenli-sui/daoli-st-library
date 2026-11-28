(* ============================================================
   DL_Motion / FC_DL_ContactDetectHystCalc
   功能：接触力双阈值滞环检测 + 接触沿计数
   版本：v1.0.0   日期：2026-11-29   轮次：R96
   依赖：仅 IEC 61131-3 标准，零跨件引用
   单位：力 [N]；计数 [次]
   组态闸：正向滞环要求 fThrOn > fThrOff，否则置组态故障码(带宽非正即无滞环)
   判据源：滞环判据一律用未夹的原始力 fForce，不做量程夹取 R24
   手算回代：thrOn=5 N，thrOff=2 N，状态=未接触
             F=5.0 → 接触置 TRUE 且计 1 沿；F=3.0 → 保持 TRUE(滞环内)
             F=1.9 → 释放；F=4.0 → 仍为未接触(未达 thrOn)  滞环行为正确
   红线：R19 非有限双判 + 出口同源；R17 无浮点数组索引；R20 计数随复位清零
   错误码：0C01 非有限入参 / 0C02 组态闸 thrOn>thrOff 不成立 / 0C03 计数溢出保护
   ============================================================ *)
FUNCTION FC_DL_ContactDetectHystCalc : BOOL
VAR_INPUT
    bReset     : BOOL;    // TRUE=滞环状态与计数复位 / TRUE resets state and counter
    fForce     : REAL := 0.0;    // 原始接触力测量 [N] / raw contact force
    fThrOn     : REAL := 5.0;    // 接触置位阈值 [N] / contact set threshold
    fThrOff    : REAL := 2.0;    // 接触释放阈值 [N] / contact reset threshold
    bStatePrev : BOOL;          // 上一拍接触状态 / previous contact state
    nEdgePrev  : INT := 0;      // 上一拍接触沿计数 [次] / previous rising edge count
END_VAR
VAR_OUTPUT
    bContact  : BOOL;    // 本拍接触状态 / contact state this scan
    bEdge     : BOOL;    // TRUE=本拍出现接触上升沿 / TRUE on rising edge
    nEdgeCnt  : INT;     // 接触上升沿累计计数 [次] / rising edge total count
    bOk       : BOOL;    // TRUE=结果可用 / TRUE when result usable
    bBad      : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    eErr      : UDINT;   // 信息/故障码，0=正常 / status code, zero is normal
END_VAR
VAR
    _bContact : BOOL;    // 内部滞环状态 / internal hysteresis state
    _nEdgeCnt : INT;     // 内部沿计数 / internal edge counter
END_VAR

bContact := FALSE;              // 接触状态出口安全值 / safe contact state
bEdge := FALSE;                 // 沿标志预置 / preset edge FALSE
nEdgeCnt := 0;                  // 计数出口安全值 / safe counter value
bOk := FALSE;                   // 结果可用标志预置 / preset usable FALSE
bBad := FALSE;                  // 本拍故障标志预置 / preset fault FALSE
eErr := 16#0000_0000;           // 状态码预置正常 / preset normal code

(* 非有限闸：NaN 自反 + Inf 差值双判，判据取原始力 R19/R24 *)
IF (fForce <> fForce) OR ((fForce - fForce) <> 0.0)
   OR (fThrOn <> fThrOn) OR ((fThrOn - fThrOn) <> 0.0)
   OR (fThrOff <> fThrOff) OR ((fThrOff - fThrOff) <> 0.0) THEN
    eErr := 16#0004_0C01;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 出口保持 FALSE/0 / keep safe outputs
END_IF

(* 组态闸：正向滞环必须有正带宽，反序组态无法产生滞环，直接判故障 *)
IF NOT (fThrOn > fThrOff) THEN
    eErr := 16#0004_0C02;    // 阈值反序码 / reversed threshold code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    RETURN;                  // 出口保持 FALSE/0 / keep safe outputs
END_IF

(* 复位优先：清零滞环状态与计数，回到安全初值 R20/R21 *)
IF bReset THEN
    bContact := FALSE;       // 复位接触状态 / reset contact state
    nEdgeCnt := 0;           // 复位沿计数 / reset edge counter
    bOk := TRUE;             // 复位结果可用 / reset result usable
    RETURN;                  // 出口已裁定 / exit decided
END_IF

_nEdgeCnt := nEdgePrev;      // 继承上拍计数 / inherit previous count
IF _nEdgeCnt < 0 THEN
    _nEdgeCnt := 0;          // 负计数纠偏 / clamp negative count
END_IF

_bContact := bStatePrev;     // 继承上拍滞环状态 / inherit previous state
IF NOT _bContact THEN
    IF fForce >= fThrOn THEN                 // 达置位阈值 / reached set threshold
        _bContact := TRUE;                   // 置接触 / set contact
        bEdge := TRUE;                       // 本拍上升沿 / rising edge this scan
        IF _nEdgeCnt < 32767 THEN
            _nEdgeCnt := _nEdgeCnt + 1;      // 沿计数自增，防溢出 / guarded increment
        ELSE
            eErr := 16#0004_0C03;            // 计数溢出保护信息码 / counter saturation
        END_IF
    END_IF
ELSE
    IF fForce <= fThrOff THEN                // 低于释放阈值 / below reset threshold
        _bContact := FALSE;                  // 释放接触 / clear contact
    END_IF
END_IF

bContact := _bContact;       // 统一出口状态赋值 / single exit state assignment
nEdgeCnt := _nEdgeCnt;       // 统一出口计数赋值 / single exit counter assignment
bOk := TRUE;                 // 结果可用 / result usable

FC_DL_ContactDetectHystCalc := _bContact;    // 返回值即接触状态 / return contact state

END_FUNCTION
