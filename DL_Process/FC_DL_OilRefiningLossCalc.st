(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OilRefiningLossCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 精炼综合损耗率计算：
 *                         损耗率 [%] = (进油量 - 出油量) / 进油量 × 100
 *                         出油 > 进油时数据倒挂（计量倒挂），损耗归 0 并告警。
 * 量纲说明 (Units)      : 油量 [t/h] 或批量 [t]（同量纲即可）；损耗率 [%]，典型 3~8。
 * 典型算例 (Example)    : In=100.0 t, Out=94.5 t → 5.5/100*100 = 5.50 %
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 进油量无效(≤0)
 *                         16#0001_0003 出>进倒挂钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-C）
 *============================================================================*)
FUNCTION FC_DL_OilRefiningLossCalc : REAL
VAR_INPUT
    fInOilTh     : REAL;                // 精炼进油量 [t/h 或 t] / Refining oil input [t/h or t]
    fOutOilTh    : REAL;                // 精炼出油量 [t/h 或 t] / Refining oil output [t/h or t]
END_VAR
VAR_OUTPUT
    fLossTh      : REAL;                // 损耗油量 [与输入同量纲] / Oil loss [same unit as inputs]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fInLoc       : REAL;                // 进油量闸后局部值 / Gated local input
    fOutLoc      : REAL;                // 出油量闸后局部值 / Gated local output
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_OilRefiningLossCalc := 0.0;
bValid                    := FALSE;
uErrorId                  := 16#0000_0000;
fLossTh                   := 0.0;
fInLoc                    := 0.0;
fOutLoc                   := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fInOilTh = fInOilTh) AND ((fInOilTh - fInOilTh) = 0.0)
AND (fOutOilTh = fOutOilTh) AND ((fOutOilTh - fOutOilTh) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜进油量域闸：分母侧，≤0 拒算（除零防护） / Input domain gate *)
IF fInOilTh <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入负值收敛（判据与出口同源） / Negative input convergence *)
fInLoc  := fInOilTh;
fOutLoc := fOutOilTh;
IF fOutLoc < 0.0 THEN
    fOutLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜损耗计算 / Loss computation *)
fLossTh := fInLoc - fOutLoc;
IF fLossTh < 0.0 THEN
    fLossTh  := 0.0;
    uErrorId := 16#0001_0003;
END_IF

FC_DL_OilRefiningLossCalc := fLossTh / fInLoc * 100.0;

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_OilRefiningLossCalc <> FC_DL_OilRefiningLossCalc)
OR ((FC_DL_OilRefiningLossCalc - FC_DL_OilRefiningLossCalc) <> 0.0) THEN
    FC_DL_OilRefiningLossCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
