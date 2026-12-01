(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ByproductGasYieldCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 荒煤气产率计算（吨煤折算）：
 *                         产率 [Nm³/t 煤] = 荒煤气流量 [Nm³/h] / 装煤量 [t/h]
 *                         （1 t = 1000 kg，流量与装煤量同为小时量，时间量纲相消）。
 * 量纲说明 (Units)      : 煤气流量 [Nm³/h]；装煤量 [t/h]；产率 [Nm³/t]，典型 320~420。
 * 典型算例 (Example)    : Gas=40000 Nm³/h, Coal=100 t/h → 40000/100 = 400.0 Nm³/t
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 装煤量无效(≤0)
 *                         16#0001_0003 输入负值钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-B）
 *============================================================================*)
FUNCTION FC_DL_ByproductGasYieldCalc : REAL
VAR_INPUT
    fGasNm3H     : REAL;                // 荒煤气流量 [Nm³/h] / Raw coke oven gas flow [Nm3/h]
    fCoalTh      : REAL;                // 装煤量 [t/h] / Coal charging rate [t/h]
END_VAR
VAR_OUTPUT
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fGasLoc      : REAL;                // 煤气流量闸后局部值 [Nm³/h] / Gated local gas flow
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_ByproductGasYieldCalc := 0.0;
bValid                      := FALSE;
uErrorId                    := 16#0000_0000;
fGasLoc                     := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fGasNm3H = fGasNm3H) AND ((fGasNm3H - fGasNm3H) = 0.0)
AND (fCoalTh = fCoalTh) AND ((fCoalTh - fCoalTh) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜装煤量域闸：分母侧，≤0 拒算（除零防护） / Coal rate domain gate, divisor protection *)
IF fCoalTh <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜煤气流量负值收敛（判据与出口同源） / Gas flow negative convergence *)
fGasLoc := fGasNm3H;
IF fGasLoc < 0.0 THEN
    fGasLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜产率计算 / Yield computation *)
FC_DL_ByproductGasYieldCalc := fGasLoc / fCoalTh;

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_ByproductGasYieldCalc <> FC_DL_ByproductGasYieldCalc)
OR ((FC_DL_ByproductGasYieldCalc - FC_DL_ByproductGasYieldCalc) <> 0.0) THEN
    FC_DL_ByproductGasYieldCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
