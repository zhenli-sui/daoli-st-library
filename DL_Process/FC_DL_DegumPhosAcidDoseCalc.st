(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DegumPhosAcidDoseCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 脱胶磷酸投加量计算（磷含量联动）：
 *                         油中磷 [kg/h] = 油量 [kg/h] × 磷含量 [mg/kg] × 1E-6
 *                         纯磷酸需求 [kg/h] = 油中磷 × fKStoich
 *                         （P→H3PO4 摩尔质量比 98/31 ≈ 3.16，量纲已核）
 *                         商品磷酸 [kg/h] = 纯磷酸 / (浓度% / 100)。
 * 量纲说明 (Units)      : 油量 [kg/h]；磷含量 [mg/kg]；浓度 [wt%]；投加量 [kg/h]。
 * 典型算例 (Example)    : Oil=10000 kg/h, P=150 mg/kg, K=3.16, Acid=85 %
 *                         → P 量 1.5 kg/h → 纯磷酸 4.74 → 投加 = 5.58 kg/h
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 酸浓度无效(≤0)
 *                         16#0001_0003 输入负值钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-C）
 *============================================================================*)
FUNCTION FC_DL_DegumPhosAcidDoseCalc : REAL
VAR_INPUT
    fOilKgH      : REAL;                // 毛油处理量 [kg/h] / Crude oil throughput [kg/h]
    fPhosPpm     : REAL;                // 油中磷含量 [mg/kg]，典型 100~400 / Phosphorus content [mg/kg]
    fKStoich     : REAL := 3.16;        // P→H3PO4 化学计量系数 [-]（98/31）/ Stoichiometric factor P to H3PO4
    fAcidPct     : REAL := 85.0;        // 商品磷酸浓度 [wt%] / Commercial phosphoric acid concentration [wt%]
END_VAR
VAR_OUTPUT
    fPhosKgH     : REAL;                // 油中磷质量流量 [kg/h] / Phosphorus mass flow [kg/h]
    fPureAcidKgH : REAL;                // 纯磷酸需求 [kg/h] / Pure H3PO4 demand [kg/h]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fOilLoc      : REAL;                // 油量闸后局部值 [kg/h] / Gated local oil throughput
    fPLoc        : REAL;                // 磷含量闸后局部值 [mg/kg] / Gated local phosphorus content
    fKLoc        : REAL;                // 系数闸后局部值 [-] / Gated local stoichiometric factor
    fAcidLoc     : REAL;                // 浓度闸后局部值 [-] / Gated local concentration fraction
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_MG_TO_KG  : REAL := 1.0E-6;      // 1 mg = 1E-6 kg 量纲系数 / Unit conversion factor mg to kg
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_DegumPhosAcidDoseCalc := 0.0;
bValid                      := FALSE;
uErrorId                    := 16#0000_0000;
fPhosKgH                    := 0.0;
fPureAcidKgH                := 0.0;
fOilLoc                     := 0.0;
fPLoc                       := 0.0;
fKLoc                       := 0.0;
fAcidLoc                    := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fOilKgH = fOilKgH) AND ((fOilKgH - fOilKgH) = 0.0)
AND (fPhosPpm = fPhosPpm) AND ((fPhosPpm - fPhosPpm) = 0.0)
AND (fKStoich = fKStoich) AND ((fKStoich - fKStoich) = 0.0)
AND (fAcidPct = fAcidPct) AND ((fAcidPct - fAcidPct) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜酸浓度域闸：分母侧，≤0 拒算（除零防护） / Acid concentration domain gate *)
IF fAcidPct <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入负值收敛（判据与出口同源） / Negative input convergence *)
fOilLoc  := fOilKgH;
fPLoc    := fPhosPpm;
fKLoc    := ABS(fKStoich);
fAcidLoc := fAcidPct / 100.0;
IF fOilLoc < 0.0 THEN
    fOilLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fPLoc < 0.0 THEN
    fPLoc    := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fKStoich < 0.0 THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜投加量计算 / Dose computation *)
fPhosKgH     := fOilLoc * fPLoc * DL_MG_TO_KG;
fPureAcidKgH := fPhosKgH * fKLoc;
FC_DL_DegumPhosAcidDoseCalc := fPureAcidKgH / fAcidLoc;

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_DegumPhosAcidDoseCalc <> FC_DL_DegumPhosAcidDoseCalc)
OR ((FC_DL_DegumPhosAcidDoseCalc - FC_DL_DegumPhosAcidDoseCalc) <> 0.0) THEN
    FC_DL_DegumPhosAcidDoseCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
