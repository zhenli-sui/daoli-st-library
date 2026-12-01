(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OvenPushForceCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 推焦电流折算推焦阻力指数 [%]：
 *                         idx = 推焦电流 [A] / 基准电流 [A] × 100
 *                         100 % = 正常阻力；> 120 % 提示焦饼收缩不良/炉墙变形，
 *                         钳位 0~200 %，超 120 % 告警不拒算。
 * 量纲说明 (Units)      : 电流 [A]；阻力指数 [%]。
 * 典型算例 (Example)    : I=180, INorm=150 → 180/150*100 = 120.0 %（触警）
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 基准电流无效(≤0)
 *                         16#0001_0003 指数越域/超限告警 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-B）
 *============================================================================*)
FUNCTION FC_DL_OvenPushForceCalc : REAL
VAR_INPUT
    fIPushA      : REAL;                // 推焦过程电流 [A] / Pushing motor current [A]
    fINormA      : REAL := 150.0;       // 基准推焦电流 [A]（标定工况）/ Baseline pushing current [A]
END_VAR
VAR_OUTPUT
    bHighIdx     : BOOL;                // 阻力指数超 120 % 提示 / Index above 120 pct hint
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fILoc        : REAL;                // 电流闸后局部值 [A] / Gated local current
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_IDX_MAX   : REAL := 200.0;       // 指数上限 [%] / Index upper bound [pct]
    DL_IDX_HIGH  : REAL := 120.0;       // 高阻力提示阈 [%] / High resistance hint threshold [pct]
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_OvenPushForceCalc := 0.0;
bValid                  := FALSE;
uErrorId                := 16#0000_0000;
bHighIdx                := FALSE;
fILoc                   := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fIPushA = fIPushA) AND ((fIPushA - fIPushA) = 0.0)
AND (fINormA = fINormA) AND ((fINormA - fINormA) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜基准电流域闸：分母侧，≤0 拒算（除零防护） / Baseline current domain gate *)
IF fINormA <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜电流负值收敛（判据与出口同源） / Negative current convergence *)
fILoc := fIPushA;
IF fILoc < 0.0 THEN
    fILoc   := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜指数计算与越界收敛 / Index computation and range convergence *)
FC_DL_OvenPushForceCalc := fILoc / fINormA * 100.0;
IF FC_DL_OvenPushForceCalc > DL_IDX_MAX THEN
    FC_DL_OvenPushForceCalc := DL_IDX_MAX;
    uErrorId := 16#0001_0003;
END_IF
IF FC_DL_OvenPushForceCalc > DL_IDX_HIGH THEN
    bHighIdx := TRUE;
END_IF

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_OvenPushForceCalc <> FC_DL_OvenPushForceCalc)
OR ((FC_DL_OvenPushForceCalc - FC_DL_OvenPushForceCalc) <> 0.0) THEN
    FC_DL_OvenPushForceCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
