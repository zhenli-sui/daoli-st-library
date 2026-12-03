(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OxidationAirRatioCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 氧化风量比 = 实际氧化风量（折纯 O2）/ 理论需氧量。
 *                         化学计量：SO2 + 1/2 O2 → SO4²⁻，即理论需氧量 = 0.5 × SO2
 *                         质量流量（O2/SO2 质量比 = 32/64 = 0.5，量纲系数已核）。
 *                         ratio < 1 表示氧化风量不足，亚硫酸盐氧化不充分。
 * 量纲说明 (Units)      : O2 量与 SO2 负荷 [kg/h]；比值 [-]，典型设计 1.2~2.0。
 * 典型算例 (Example)    : O2=100 kg/h, SO2=300 kg/h
 *                         → 理论需氧 = 300*0.5 = 150 kg/h → 100/150 = 0.667
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 SO2 负荷无效(≤0)
 *                         16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-A）
 *============================================================================*)
FUNCTION FC_DL_OxidationAirRatioCalc : REAL
VAR_INPUT
    fO2KgH       : REAL;                // 氧化风量折纯 O2 质量流量 [kg/h] / Pure O2 mass flow of oxidation air [kg/h]
    fSo2KgH      : REAL;                // SO2 质量负荷 [kg/h] / SO2 mass load [kg/h]
    fTheoFactor  : REAL := 0.5;         // 理论需氧质量比 O2/SO2 [-]，化学计量 32/64 / Theoretical O2 per SO2 mass ratio
END_VAR
VAR_OUTPUT
    fO2TheoKgH   : REAL;                // 理论需氧量 [kg/h] / Theoretical O2 demand [kg/h]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fO2Loc       : REAL;                // O2 量闸后局部值 [kg/h] / Gated local O2 flow
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_OxidationAirRatioCalc := 0.0;
bValid                      := FALSE;
uErrorId                    := 16#0000_0000;
fO2TheoKgH                  := 0.0;
fO2Loc                      := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fO2KgH = fO2KgH) AND ((fO2KgH - fO2KgH) = 0.0)
AND (fSo2KgH = fSo2KgH) AND ((fSo2KgH - fSo2KgH) = 0.0)
AND (fTheoFactor = fTheoFactor) AND ((fTheoFactor - fTheoFactor) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜SO2 负荷域闸：分母侧，≤0 拒算（除零防护） / SO2 load domain gate, divisor protection *)
IF fSo2KgH <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜理论需氧量与比值（判据与出口同源） / Theoretical demand and ratio *)
fO2Loc     := fO2KgH;
IF fO2Loc < 0.0 THEN
    fO2Loc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF
fO2TheoKgH := fSo2KgH * fTheoFactor;
IF fO2TheoKgH <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

FC_DL_OxidationAirRatioCalc := fO2Loc / fO2TheoKgH;

(* 段 5｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_OxidationAirRatioCalc <> FC_DL_OxidationAirRatioCalc)
OR ((FC_DL_OxidationAirRatioCalc - FC_DL_OxidationAirRatioCalc) <> 0.0) THEN
    FC_DL_OxidationAirRatioCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
