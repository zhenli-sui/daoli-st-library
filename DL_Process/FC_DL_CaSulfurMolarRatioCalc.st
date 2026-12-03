(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CaSulfurMolarRatioCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 钙硫摩尔比 Ca/S 计算：
 *                         nCa = mCaCO3 / 100.09 [kmol/h]；nS = mSO2 / 64.06 [kmol/h]
 *                         ratio = nCa / nS
 *                         摩尔质量取 CaCO3 = 100.09 g/mol、SO2 = 64.06 g/mol
 *                         （1 kmol 的 kg 数在数值上等于摩尔质量 g/mol）。
 * 量纲说明 (Units)      : 投加量/负荷 [kg/h]；摩尔比 [-]，典型设计值 1.02~1.08。
 * 典型算例 (Example)    : CaCO3=500 kg/h, SO2=300 kg/h
 *                         → (500/100.09)/(300/64.06) = 4.9955/4.6831 = 1.0667
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 SO2 负荷无效(≤0)
 *                         16#0001_0003 摩尔比越域钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-A）
 *============================================================================*)
FUNCTION FC_DL_CaSulfurMolarRatioCalc : REAL
VAR_INPUT
    fCaCO3KgH  : REAL;                  // CaCO3 纯量投加速率 [kg/h] / Pure CaCO3 feed rate [kg/h]
    fSo2KgH    : REAL;                  // SO2 质量负荷 [kg/h] / SO2 mass load [kg/h]
END_VAR
VAR_OUTPUT
    fNCaKmolH  : REAL;                  // 钙摩尔流量 [kmol/h] / Calcium molar flow [kmol/h]
    fNSKmolH   : REAL;                  // 硫摩尔流量 [kmol/h] / Sulfur molar flow [kmol/h]
    bValid     : BOOL;                  // 本拍输出有效 / Output valid this cycle
    uErrorId   : UDINT;                 // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_M_CA_CO3  : REAL := 100.09;      // CaCO3 摩尔质量 [g/mol] / Molar mass of CaCO3 [g/mol]
    DL_M_SO2     : REAL := 64.06;       // SO2 摩尔质量 [g/mol] / Molar mass of SO2 [g/mol]
    DL_RATIO_MAX : REAL := 3.0;         // 摩尔比合理上限 [-]，防投加量误填 / Reasonable upper bound of Ca/S ratio
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_CaSulfurMolarRatioCalc := 0.0;
bValid                       := FALSE;
uErrorId                     := 16#0000_0000;
fNCaKmolH                    := 0.0;
fNSKmolH                     := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fCaCO3KgH = fCaCO3KgH) AND ((fCaCO3KgH - fCaCO3KgH) = 0.0)
AND (fSo2KgH = fSo2KgH) AND ((fSo2KgH - fSo2KgH) = 0.0) THEN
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

(* 段 4｜摩尔流量与摩尔比计算（CaCO3 负值收敛到 0） / Molar flow and Ca/S ratio *)
IF fCaCO3KgH < 0.0 THEN
    uErrorId    := 16#0001_0003;
    fNCaKmolH   := 0.0;
ELSE
    fNCaKmolH := fCaCO3KgH / DL_M_CA_CO3;
END_IF
fNSKmolH := fSo2KgH / DL_M_SO2;

FC_DL_CaSulfurMolarRatioCalc := fNCaKmolH / fNSKmolH;

(* 段 5｜摩尔比上限钳位：超限多因投加量误填，钳上限并告警 / Ratio upper clamp *)
IF FC_DL_CaSulfurMolarRatioCalc > DL_RATIO_MAX THEN
    FC_DL_CaSulfurMolarRatioCalc := DL_RATIO_MAX;
    uErrorId := 16#0001_0003;
END_IF

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_CaSulfurMolarRatioCalc <> FC_DL_CaSulfurMolarRatioCalc)
OR ((FC_DL_CaSulfurMolarRatioCalc - FC_DL_CaSulfurMolarRatioCalc) <> 0.0) THEN
    FC_DL_CaSulfurMolarRatioCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
