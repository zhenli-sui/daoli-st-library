(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AbsorberPhTrimCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 吸收塔 pH 死区 + 斜率修正输出 [%]：
 *                         dev = pH - pHSet；|dev| ≤ 死区 → trim = 0；
 *                         超出死区 → trim = (dev - sign(dev)*死区) * gain，
 *                         边界连续无阶跃，总输出再钳位 ±fTrimMaxPct。
 *                         输出符号约定：pH 偏高（石灰石过量）→ 正 trim 表示
 *                         建议下调给浆量；由上层决定作用方向。
 * 量纲说明 (Units)      : pH 无量纲；死区 [pH]；增益 [%/pH]；trim [%]。
 * 典型算例 (Example)    : pH=5.60, Set=5.30, 死区=0.15, gain=25, max=10
 *                         → dev=0.30，超死区 0.15 → trim = 0.15*25 = 3.75 %
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0003 参数越域钳位
 *                         （负死区/负增益/超上限均告警不拒算）｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-A）
 *============================================================================*)
FUNCTION FC_DL_AbsorberPhTrimCalc : REAL
VAR_INPUT
    fPh          : REAL;                // 实测浆液 pH [-] / Measured slurry pH
    fPhSet       : REAL;                // pH 设定值 [-]，典型 5.3 / pH setpoint
    fDeadband    : REAL := 0.15;        // 死区半宽 [pH]，负值取绝对值 / Deadband half-width [pH]
    fGain        : REAL := 25.0;        // 斜率增益 [%/pH] / Slope gain [pct per pH]
    fTrimMaxPct  : REAL := 10.0;        // trim 输出上限 [%] / Trim output upper limit [pct]
END_VAR
VAR_OUTPUT
    fDeviation   : REAL;                // 原始偏差 pH-pHSet [pH] / Raw deviation from setpoint [pH]
    bInDeadband  : BOOL;                // 当前处于死区内 / Currently inside the deadband
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fDevLoc      : REAL;                // 偏差局部副本 [pH] / Local copy of deviation
    fDbLoc       : REAL;                // 死区局部副本（闸后） [pH] / Gated local deadband
    fGainLoc     : REAL;                // 增益局部副本（闸后） [%/pH] / Gated local gain
    fMaxLoc      : REAL;                // 上限局部副本（闸后） [%] / Gated local upper limit
    fSign        : REAL;                // 自建符号函数结果 +1.0/-1.0 / Self-built sign, +1.0 or -1.0
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_AbsorberPhTrimCalc := 0.0;
bValid                   := FALSE;
uErrorId                 := 16#0000_0000;
fDeviation               := 0.0;
bInDeadband              := FALSE;
fDevLoc                  := 0.0;
fDbLoc                   := 0.0;
fGainLoc                 := 0.0;
fMaxLoc                  := 0.0;
fSign                    := 1.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fPh = fPh) AND ((fPh - fPh) = 0.0)
AND (fPhSet = fPhSet) AND ((fPhSet - fPhSet) = 0.0)
AND (fDeadband = fDeadband) AND ((fDeadband - fDeadband) = 0.0)
AND (fGain = fGain) AND ((fGain - fGain) = 0.0)
AND (fTrimMaxPct = fTrimMaxPct) AND ((fTrimMaxPct - fTrimMaxPct) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜参数域闸：负死区/负增益取绝对值告警，上限 ≤0 拒算（除零防护） / Parameter domain gates *)
fDbLoc := ABS(fDeadband);
IF fDeadband < 0.0 THEN
    uErrorId := 16#0001_0003;
END_IF
fGainLoc := ABS(fGain);
IF fGain < 0.0 THEN
    uErrorId := 16#0001_0003;
END_IF
IF fTrimMaxPct <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0003;
    RETURN;
END_IF
fMaxLoc := fTrimMaxPct;

(* 段 4｜偏差计算：判据与出口同源 fDevLoc / Deviation computation *)
fDevLoc    := fPh - fPhSet;
fDeviation := fDevLoc;

(* 段 5｜死区判定（容差比较，禁浮点判等） / Deadband test with tolerance *)
IF ABS(fDevLoc) <= fDbLoc + DL_FLOAT_EPS THEN
    bInDeadband := TRUE;
    FC_DL_AbsorberPhTrimCalc := 0.0;
ELSE
    IF fDevLoc >= 0.0 THEN
        fSign := 1.0;
    ELSE
        fSign := -1.0;
    END_IF
    FC_DL_AbsorberPhTrimCalc := LIMIT(-fMaxLoc, (fDevLoc - fSign * fDbLoc) * fGainLoc, fMaxLoc);
END_IF

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_AbsorberPhTrimCalc <> FC_DL_AbsorberPhTrimCalc)
OR ((FC_DL_AbsorberPhTrimCalc - FC_DL_AbsorberPhTrimCalc) <> 0.0) THEN
    FC_DL_AbsorberPhTrimCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
