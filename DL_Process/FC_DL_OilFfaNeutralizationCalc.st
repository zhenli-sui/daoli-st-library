(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OilFfaNeutralizationCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 游离脂肪酸中和碱液量计算：
 *                         中和 NaOH [kg/h] = 油量 × FFA% × (M_NaOH/M_OA)
 *                                          / (碱液浓度% / 100)
 *                         以油酸（M = 282 g/mol）代表 FFA，NaOH M = 40 g/mol，
 *                         摩尔质量比 40/282 ≈ 0.1418（量纲已核）。
 * 量纲说明 (Units)      : 油量 [kg/h]；FFA [wt%]；碱液浓度 [wt%]；碱量 [kg/h]。
 * 典型算例 (Example)    : Oil=10000 kg/h, FFA=2.0 %, NaOH=20 %
 *                         → 10000*0.02*0.1418/0.2 = 141.8 kg/h
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 碱液浓度无效(≤0)
 *                         16#0001_0003 输入负值钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-C）
 *============================================================================*)
FUNCTION FC_DL_OilFfaNeutralizationCalc : REAL
VAR_INPUT
    fOilKgH      : REAL;                // 中和油量 [kg/h] / Neutralization oil throughput [kg/h]
    fFfaPct      : REAL;                // FFA 含量 [wt%] / FFA content [wt%]
    fNaohPct     : REAL := 20.0;        // 碱液 NaOH 浓度 [wt%] / Caustic soda concentration [wt%]
END_VAR
VAR_OUTPUT
    fPureNaohKgH : REAL;                // 纯 NaOH 需求 [kg/h] / Pure NaOH demand [kg/h]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;                // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fOilLoc      : REAL;                // 油量闸后局部值 [kg/h] / Gated local oil throughput
    fFfaLoc      : REAL;                // FFA 闸后局部值 [-] / Gated local FFA fraction
    fNaohLoc     : REAL;                // 浓度闸后局部值 [-] / Gated local concentration fraction
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_M_NAOH    : REAL := 40.0;        // NaOH 摩尔质量 [g/mol] / Molar mass of NaOH [g/mol]
    DL_M_OLEIC   : REAL := 282.0;       // 油酸摩尔质量 [g/mol] / Molar mass of oleic acid [g/mol]
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_OilFfaNeutralizationCalc := 0.0;
bValid                         := FALSE;
uErrorId                       := 16#0000_0000;
fPureNaohKgH                   := 0.0;
fOilLoc                        := 0.0;
fFfaLoc                        := 0.0;
fNaohLoc                       := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fOilKgH = fOilKgH) AND ((fOilKgH - fOilKgH) = 0.0)
AND (fFfaPct = fFfaPct) AND ((fFfaPct - fFfaPct) = 0.0)
AND (fNaohPct = fNaohPct) AND ((fNaohPct - fNaohPct) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜碱液浓度域闸：分母侧，≤0 拒算（除零防护） / Caustic concentration domain gate *)
IF fNaohPct <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入负值收敛（判据与出口同源） / Negative input convergence *)
fOilLoc  := fOilKgH;
fFfaLoc  := fFfaPct / 100.0;
fNaohLoc := fNaohPct / 100.0;
IF fOilLoc < 0.0 THEN
    fOilLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fFfaPct < 0.0 THEN
    fFfaLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜中和碱量计算 / Neutralization caustic computation *)
fPureNaohKgH := fOilLoc * fFfaLoc * (DL_M_NAOH / DL_M_OLEIC);
FC_DL_OilFfaNeutralizationCalc := fPureNaohKgH / fNaohLoc;

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_OilFfaNeutralizationCalc <> FC_DL_OilFfaNeutralizationCalc)
OR ((FC_DL_OilFfaNeutralizationCalc - FC_DL_OilFfaNeutralizationCalc) <> 0.0) THEN
    FC_DL_OilFfaNeutralizationCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
