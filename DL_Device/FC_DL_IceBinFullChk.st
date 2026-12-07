(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IceBinFullChk
 * 所属子库 (Sublibrary) : DL_Device
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS），全 BOOL/REAL 运算
 * 功能描述 (Function)   : 冰满三判据判别（料位/扭矩/时间）：
 *                         bLevelOk  = 料位满信号有效（或超声料位 ≥ 判据值）
 *                         bTorqueOk = 输冰扭矩 ≥ 判据扭矩
 *                         bTimeOk   = 持续满仓时间信号有效（上层自保持）
 *                         bBinFull  = 三判据同时成立（与逻辑，无内部状态）。
 *                       【无状态口径】持续满仓时间的计时与自保持由调用方实现
 *                       （FC 无内部状态），本件只做三判据瞬时判别与归因分解，
 *                       每个判据独立输出便于现场归因（R190 归因唯一口径）。
 * 量纲说明 (Units)      : 料位 [m]；扭矩 [% 额定]；布尔信号 [-]。
 * 典型算例 (Example)    : 料位 1.4 m ≥ 1.2 m、扭矩 85 % ≥ 80 %、
 *                         bTimeFullSig=TRUE → bBinFull = TRUE
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 判据限值无效(≤0)
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（纯判别无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-D）
 *============================================================================*)
FUNCTION FC_DL_IceBinFullChk : BOOL
VAR_INPUT
    bLevelFullSig : BOOL;               // 料位满信号（开关型）/ Level full signal (switch type)
    fLevelM       : REAL;               // 超声折算料位 [m]（开关型信号为主时给 0）/ Ultrasonic level [m]
    fLevelLimM    : REAL := 1.2;        // 料位判据限值 [m] / Level criterion limit [m]
    fTorquePct    : REAL;               // 输冰扭矩 [额定%] / Ice conveying torque [pct rated]
    fTorqueLimPct : REAL := 80.0;       // 扭矩判据限值 [额定%] / Torque criterion limit [pct rated]
    bTimeFullSig  : BOOL;               // 持续满仓时间信号（上层自保持）/ Sustained full-time signal held by caller
END_VAR
VAR_OUTPUT
    bLevelOk      : BOOL;               // 判据 1：料位成立 / Criterion 1: level met
    bTorqueOk     : BOOL;               // 判据 2：扭矩成立 / Criterion 2: torque met
    bTimeOk       : BOOL;               // 判据 3：时间成立 / Criterion 3: time met
    bValid        : BOOL;               // 本拍输出有效 / Output valid this cycle
    uErrorId      : UDINT;              // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fLevelLoc     : REAL;               // 料位闸后局部值 [m] / Gated local level
    fLevelLimLoc  : REAL;               // 料位限值闸后局部值 [m] / Gated local level limit
    fTorqueLoc    : REAL;               // 扭矩闸后局部值 [额定%] / Gated local torque
    fTorqueLimLoc : REAL;               // 扭矩限值闸后局部值 [额定%] / Gated local torque limit
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS  : REAL := 1.0E-6;     // 浮点判零容差 / Float zero tolerance
END_VAR

(* 段 1｜安全预置：安全侧 = 不判满（防误停输冰链）/ Safe preset: fail-safe means not full *)
FC_DL_IceBinFullChk := FALSE;
bValid              := FALSE;
uErrorId            := 16#0000_0000;
bLevelOk            := FALSE;
bTorqueOk           := FALSE;
bTimeOk             := FALSE;
fLevelLoc           := 0.0;
fLevelLimLoc        := 0.0;
fTorqueLoc          := 0.0;
fTorqueLimLoc       := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fLevelM = fLevelM) AND ((fLevelM - fLevelM) = 0.0)
AND (fLevelLimM = fLevelLimM) AND ((fLevelLimM - fLevelLimM) = 0.0)
AND (fTorquePct = fTorquePct) AND ((fTorquePct - fTorquePct) = 0.0)
AND (fTorqueLimPct = fTorqueLimPct) AND ((fTorqueLimPct - fTorqueLimPct) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜判据限值域闸：≤0 拒算（无意义判据防护） / Criterion limit domain gate *)
IF (fLevelLimM <= DL_FLOAT_EPS) OR (fTorqueLimPct <= DL_FLOAT_EPS) THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入负值收敛（判据与出口同源） / Negative input convergence *)
fLevelLoc      := fLevelM;
fLevelLimLoc   := fLevelLimM;
fTorqueLoc     := fTorquePct;
fTorqueLimLoc  := fTorqueLimPct;
IF fLevelLoc < 0.0 THEN
    fLevelLoc := 0.0;
    uErrorId  := 16#0001_0003;
END_IF
IF fTorqueLoc < 0.0 THEN
    fTorqueLoc := 0.0;
    uErrorId   := 16#0001_0003;
END_IF

(* 段 5｜三判据独立判别（归因唯一：各判据独立出口） / Three independent criteria *)
bLevelOk  := bLevelFullSig OR (fLevelLoc >= fLevelLimLoc);
bTorqueOk := fTorqueLoc >= fTorqueLimLoc;
bTimeOk   := bTimeFullSig;

(* 段 6｜冰满判定：三判据与逻辑 / Full decision: AND of three criteria *)
FC_DL_IceBinFullChk := bLevelOk AND bTorqueOk AND bTimeOk;

bValid := TRUE;
END_FUNCTION
