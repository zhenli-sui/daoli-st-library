(* ============================================================
   DL_Motion / FC_DL_ComplianceOffsetLimitCalc
   功能：柔顺偏移安全包络限幅(位置包络 + 速度限双闸)，越包络锁存标志
   版本：v1.0.0   日期：2026-11-29   轮次：R96
   依赖：仅 IEC 61131-3 标准，零跨件引用
   单位：偏移 [mm]，偏移速度 [mm/s]，包络 [mm]，速度限 [mm/s]
   语义：本件只限柔顺**偏移增量**与偏移速度，不改轴坐标(与软限位件分工不同)
   手算回代：fEnvMax=1.5 mm，fVelMax=20 mm/s
             fOffsetIn=2.0 → 输出 1.5 且锁存 bEnvLatch=TRUE
             fOffsetVel=25.0 → 输出 20.0，同一锁存位亦置位(越限即锁存)
             复位沿后锁存清零，需再次越限才重新锁存
   红线：R19 非有限双判 + 出口写安全值；R20 锁存位仅由 bReset 清除，路径可达；
         R24 判据取未夹原始入参，夹取在后
   错误码：0F01 非有限入参 / 0F02 组态域越界 / 0F03 越包络锁存 / 0F04 速度越限锁存
   ============================================================ *)
FUNCTION FC_DL_ComplianceOffsetLimitCalc : REAL
VAR_INPUT
    bReset     : BOOL;    // TRUE=包络锁存复位 / TRUE clears the envelope latch
    fOffsetIn  : REAL := 0.0;    // 原始偏移指令 [mm] / raw offset command
    fOffsetVel : REAL := 0.0;    // 原始偏移速度 [mm/s] / raw offset velocity
    fEnvMax    : REAL := 1.0;    // 偏移包络绝对值 [mm] / offset envelope
    fVelMax    : REAL := 10.0;   // 偏移速度限绝对值 [mm/s] / offset velocity limit
    bLatchPrev : BOOL;           // 上一拍锁存状态 / previous latch state
END_VAR
VAR_OUTPUT
    fOffsetOut : REAL;    // 包络内偏移 [mm] / offset inside envelope
    fVelOut    : REAL;    // 限速后偏移速度 [mm/s] / limited offset velocity
    bEnvLatch  : BOOL;    // TRUE=越包络已锁存 / TRUE when envelope exceeded latched
    bOk        : BOOL;    // TRUE=结果可用 / TRUE when result usable
    bBad       : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    eErr       : UDINT;   // 信息/故障码，0=正常 / status code, zero is normal
END_VAR
VAR
    _fOffset : REAL;    // 夹取后偏移 [mm] / clamped offset
    _fVel    : REAL;    // 夹取后速度 [mm/s] / clamped velocity
    _bLatch  : BOOL;    // 内部锁存状态 / internal latch state
END_VAR

FC_DL_ComplianceOffsetLimitCalc := 0.0;    // 返回值预置安全零点 / preset safe zero
fOffsetOut := 0.0;                         // 偏移出口安全值 / safe offset
fVelOut := 0.0;                            // 速度出口安全值 / safe velocity
bEnvLatch := FALSE;                        // 锁存出口安全值 / safe latch state
bOk := FALSE;                              // 结果可用标志预置 / preset usable FALSE
bBad := FALSE;                             // 本拍故障标志预置 / preset fault FALSE
eErr := 16#0000_0000;                      // 状态码预置正常 / preset normal code

(* 非有限闸：NaN 自反 + Inf 差值双判，判据取未夹原始入参 R19/R24 *)
IF (fOffsetIn <> fOffsetIn) OR ((fOffsetIn - fOffsetIn) <> 0.0)
   OR (fOffsetVel <> fOffsetVel) OR ((fOffsetVel - fOffsetVel) <> 0.0)
   OR (fEnvMax <> fEnvMax) OR ((fEnvMax - fEnvMax) <> 0.0)
   OR (fVelMax <> fVelMax) OR ((fVelMax - fVelMax) <> 0.0) THEN
    eErr := 16#0004_0F01;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    bEnvLatch := TRUE;       // 传感器域失效按越包络锁存处理 / latch on invalid domain
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF

(* 组态域闸：两个限值必须为正有限量，否则夹取无意义 *)
IF (fEnvMax <= 0.0) OR (fVelMax <= 0.0) THEN
    eErr := 16#0004_0F02;    // 组态域越界码 / configuration domain code
    bBad := TRUE;            // 置本拍故障 / set fault flag
    bEnvLatch := TRUE;       // 组态非法同样锁存 / latch on invalid configuration
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF

(* 锁存复位作用域：只清锁存，不动输入与出口计算 R20 *)
IF bReset THEN
    _bLatch := FALSE;        // 复位锁存 / clear the latch
ELSE
    _bLatch := bLatchPrev;   // 继承上拍锁存 / inherit previous latch
END_IF

(* 位置包络闸：判据用原始偏移，触限后夹取并锁存 *)
IF fOffsetIn > fEnvMax THEN
    _fOffset := fEnvMax;     // 钳到正包络 / clamp to positive envelope
    _bLatch := TRUE;         // 越包络锁存 / latch envelope violation
    eErr := 16#0004_0F03;    // 越包络锁存信息码 / envelope violation info
ELSIF fOffsetIn < -fEnvMax THEN
    _fOffset := -fEnvMax;    // 钳到负包络 / clamp to negative envelope
    _bLatch := TRUE;         // 越包络锁存 / latch envelope violation
    eErr := 16#0004_0F03;    // 越包络锁存信息码 / envelope violation info
ELSE
    _fOffset := fOffsetIn;   // 包络内原值透传 / pass through inside envelope
END_IF

(* 速度限闸：独立判据、独立码位，与位置包络互不顶替 R19 归因唯一 *)
IF fOffsetVel > fVelMax THEN
    _fVel := fVelMax;        // 钳到正速度限 / clamp to positive velocity limit
    _bLatch := TRUE;         // 速度越限锁存 / latch velocity violation
    eErr := 16#0004_0F04;    // 速度越限锁存信息码 / velocity violation info
ELSIF fOffsetVel < -fVelMax THEN
    _fVel := -fVelMax;       // 钳到负速度限 / clamp to negative velocity limit
    _bLatch := TRUE;         // 速度越限锁存 / latch velocity violation
    eErr := 16#0004_0F04;    // 速度越限锁存信息码 / velocity violation info
ELSE
    _fVel := fOffsetVel;     // 限内原值透传 / pass through inside limit
END_IF

fOffsetOut := _fOffset;                          // 统一出口偏移赋值 / single exit offset
fVelOut := _fVel;                                // 统一出口速度赋值 / single exit velocity
bEnvLatch := _bLatch;                            // 统一出口锁存赋值 / single exit latch
FC_DL_ComplianceOffsetLimitCalc := _fOffset;     // 返回偏移量 / return offset
bOk := TRUE;                                     // 结果可用 / result usable

END_FUNCTION
