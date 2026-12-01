(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IceMeltLossCalc
 * 所属子库 (Sublibrary) : DL_Device
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 储运融冰损耗率计算：
 *                         损耗率 [%] = (起运冰量 - 到货冰量) / 起运冰量 × 100
 *                         到货 > 起运（复冰/计量倒挂）时损耗归 0 并告警。
 * 量纲说明 (Units)      : 冰量 [kg 或 t]（同量纲即可）；损耗率 [%]，典型 <5 合格。
 * 典型算例 (Example)    : M0=10000 kg, M1=9700 kg → 300/10000*100 = 3.0 %
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 起运量无效(≤0)
 *                         16#0001_0003 到货>起运倒挂钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-D）
 *============================================================================*)
FUNCTION FC_DL_IceMeltLossCalc : REAL
VAR_INPUT
    fMass0Kg     : REAL;                // 起运冰量 [kg 或 t] / Ice mass at departure [kg or t]
    fMass1Kg     : REAL;                // 到货冰量 [kg 或 t] / Ice mass at arrival [kg or t]
END_VAR
VAR_OUTPUT
    fLossMassKg  : REAL;                // 融冰损耗量 [与输入同量纲] / Melted mass loss [same unit as inputs]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;                // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fM0Loc       : REAL;                // 起运量闸后局部值 / Gated local departure mass
    fM1Loc       : REAL;                // 到货量闸后局部值 / Gated local arrival mass
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_IceMeltLossCalc := 0.0;
bValid                := FALSE;
uErrorId              := 16#0000_0000;
fLossMassKg           := 0.0;
fM0Loc                := 0.0;
fM1Loc                := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fMass0Kg = fMass0Kg) AND ((fMass0Kg - fMass0Kg) = 0.0)
AND (fMass1Kg = fMass1Kg) AND ((fMass1Kg - fMass1Kg) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜起运量域闸：分母侧，≤0 拒算（除零防护） / Departure mass domain gate *)
IF fMass0Kg <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入负值收敛（判据与出口同源） / Negative input convergence *)
fM0Loc := fMass0Kg;
fM1Loc := fMass1Kg;
IF fM1Loc < 0.0 THEN
    fM1Loc   := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜损耗计算 / Loss computation *)
fLossMassKg := fM0Loc - fM1Loc;
IF fLossMassKg < 0.0 THEN
    fLossMassKg := 0.0;
    uErrorId    := 16#0001_0003;
END_IF

FC_DL_IceMeltLossCalc := fLossMassKg / fM0Loc * 100.0;

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_IceMeltLossCalc <> FC_DL_IceMeltLossCalc)
OR ((FC_DL_IceMeltLossCalc - FC_DL_IceMeltLossCalc) <> 0.0) THEN
    FC_DL_IceMeltLossCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
