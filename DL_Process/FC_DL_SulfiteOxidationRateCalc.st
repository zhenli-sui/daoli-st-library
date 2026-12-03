(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SulfiteOxidationRateCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT/EXP），全 REAL 运算
 * 功能描述 (Function)   : 亚硫酸盐氧化率折算（烟气 O2 富余经验模型）：
 *                         rate = 100 * (1 - EXP(-fKExp * fO2Pct)) [%]
 *                         O2 = 0 % → 0 %（不氧化）；O2 = 5 %、k=0.8 → 98.17 %。
 *                         EXP 实参先钳位 [-10, +10]，避免上溢与下溢发散。
 * 量纲说明 (Units)      : 烟气含氧量 [vol%]；氧化率 [%]。
 * 典型算例 (Example)    : O2=4.0 vol%, k=0.8
 *                         → EXP(-3.2)=0.04076 → 100*(1-0.04076) = 95.9 %
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0003 输入越域钳位
 *                         16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-A）
 *============================================================================*)
FUNCTION FC_DL_SulfiteOxidationRateCalc : REAL
VAR_INPUT
    fO2Pct       : REAL;                // 烟气含氧量 [vol%]，典型 3~6 / Flue gas O2 content [vol%]
    fKExp        : REAL := 0.8;         // 经验速率系数 [1/vol%] / Empirical rate coefficient [1/vol%]
END_VAR
VAR_OUTPUT
    fExpArg      : REAL;                // EXP 实参（钳位后） [-] / Clamped EXP argument
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fO2Loc       : REAL;                // O2 闸后局部值 [vol%] / Gated local O2 content
    fKLoc        : REAL;                // 系数闸后局部值 [1/vol%] / Gated local coefficient
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_ARG_MIN   : REAL := -10.0;       // EXP 实参下限 [-] / EXP argument lower bound
    DL_ARG_MAX   : REAL := 10.0;        // EXP 实参上限 [-] / EXP argument upper bound
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_SulfiteOxidationRateCalc := 0.0;
bValid                         := FALSE;
uErrorId                       := 16#0000_0000;
fExpArg                        := 0.0;
fO2Loc                         := 0.0;
fKLoc                          := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fO2Pct = fO2Pct) AND ((fO2Pct - fO2Pct) = 0.0)
AND (fKExp = fKExp) AND ((fKExp - fKExp) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜输入越域收敛：O2 负值归 0，系数取绝对值（负 k 会使 rate 负发散） / Input range convergence *)
fO2Loc := fO2Pct;
IF fO2Loc < 0.0 THEN
    fO2Loc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF
fKLoc := ABS(fKExp);
IF fKExp < 0.0 THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 4｜EXP 实参钳位并求氧化率 / Clamp EXP argument and compute oxidation rate *)
fExpArg := LIMIT(DL_ARG_MIN, -fKLoc * fO2Loc, DL_ARG_MAX);
FC_DL_SulfiteOxidationRateCalc := 100.0 * (1.0 - EXP(fExpArg));

(* 段 5｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_SulfiteOxidationRateCalc <> FC_DL_SulfiteOxidationRateCalc)
OR ((FC_DL_SulfiteOxidationRateCalc - FC_DL_SulfiteOxidationRateCalc) <> 0.0) THEN
    FC_DL_SulfiteOxidationRateCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

(* 段 6｜速率收敛到 [0,100] / Rate convergence to [0,100] *)
FC_DL_SulfiteOxidationRateCalc := LIMIT(0.0, FC_DL_SulfiteOxidationRateCalc, 100.0);

bValid := TRUE;
END_FUNCTION
