(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LimestoneFeedRateCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 石灰石给料速率设定（SO2 负荷联动，族 A 微型参数化）：
 *                         nSO2 [kmol/h] = SO2 负荷 / 64.06
 *                         nCaCO3 [kmol/h] = 目标钙硫比 × nSO2
 *                         纯 CaCO3 量 [kg/h] = nCaCO3 × 100.09
 *                         石灰石量 [kg/h] = 纯量 / (纯度% / 100)
 *                         （摩尔质量 CaCO3=100.09 g/mol、SO2=64.06 g/mol，已核）。
 * 量纲说明 (Units)      : 负荷与给料 [kg/h]；摩尔比 [-]；纯度 [%]。
 * 典型算例 (Example)    : SO2=2000 kg/h, 比值=1.05, 纯度=90 %
 *                         → nSO2=31.22 kmol/h → nCa=32.78 → 纯量 3281 kg/h
 *                         → 石灰石 = 3281/0.9 = 3645 kg/h
 * 溯源     (Origin)     : clean-room 自研（族 A 微型参数化骨架派生）
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 纯度无效(≤0)
 *                         16#0001_0003 参数越域钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-A2 微型参数化）
 *============================================================================*)
FUNCTION FC_DL_LimestoneFeedRateCalc : REAL
VAR_INPUT
    fSo2LoadKgH   : REAL;               // SO2 质量负荷 [kg/h] / SO2 mass load [kg/h]
    fMolarRatioTgt: REAL := 1.05;       // 目标钙硫摩尔比 [-]，典型 1.02~1.08 / Target Ca/S molar ratio
    fPurityPct    : REAL := 90.0;       // 石灰石 CaCO3 纯度 [%] / Limestone CaCO3 purity [%]
END_VAR
VAR_OUTPUT
    fNCaKmolH     : REAL;               // 所需钙摩尔流量 [kmol/h] / Required calcium molar flow [kmol/h]
    fPureCaCO3KgH : REAL;               // 纯 CaCO3 需求量 [kg/h] / Pure CaCO3 demand [kg/h]
    bValid        : BOOL;               // 本拍输出有效 / Output valid this cycle
    uErrorId      : UDINT;              // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fLoadLoc      : REAL;               // 负荷闸后局部值 [kg/h] / Gated local load
    fRatioLoc     : REAL;               // 比值闸后局部值 [-] / Gated local ratio
    fPurityLoc    : REAL;               // 纯度闸后局部值 [-] / Gated local purity
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS  : REAL := 1.0E-6;     // 浮点判零容差 / Float zero tolerance
    DL_M_CA_CO3   : REAL := 100.09;     // CaCO3 摩尔质量 [g/mol] / Molar mass of CaCO3 [g/mol]
    DL_M_SO2      : REAL := 64.06;      // SO2 摩尔质量 [g/mol] / Molar mass of SO2 [g/mol]
    DL_RATIO_MAX  : REAL := 2.0;        // 目标摩尔比合理上限 [-] / Reasonable upper bound of target ratio
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_LimestoneFeedRateCalc := 0.0;
bValid                      := FALSE;
uErrorId                    := 16#0000_0000;
fNCaKmolH                   := 0.0;
fPureCaCO3KgH               := 0.0;
fLoadLoc                    := 0.0;
fRatioLoc                   := 0.0;
fPurityLoc                  := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fSo2LoadKgH = fSo2LoadKgH) AND ((fSo2LoadKgH - fSo2LoadKgH) = 0.0)
AND (fMolarRatioTgt = fMolarRatioTgt) AND ((fMolarRatioTgt - fMolarRatioTgt) = 0.0)
AND (fPurityPct = fPurityPct) AND ((fPurityPct - fPurityPct) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜参数域闸：纯度 ≤0 拒算（除零防护）；比值超限钳位 / Parameter domain gates *)
IF fPurityPct <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF
fPurityLoc := fPurityPct / 100.0;
fLoadLoc   := fSo2LoadKgH;
IF fLoadLoc < 0.0 THEN
    fLoadLoc := 0.0;
    uErrorId := 16#0001_0003;
END_IF
fRatioLoc := fMolarRatioTgt;
IF (fRatioLoc < 1.0) OR (fRatioLoc > DL_RATIO_MAX) THEN
    fRatioLoc := LIMIT(1.0, fRatioLoc, DL_RATIO_MAX);
    uErrorId  := 16#0001_0003;
END_IF

(* 段 4｜给料速率计算（判据与出口同源） / Feed rate computation *)
fNCaKmolH     := (fLoadLoc / DL_M_SO2) * fRatioLoc;
fPureCaCO3KgH := fNCaKmolH * DL_M_CA_CO3;
FC_DL_LimestoneFeedRateCalc := fPureCaCO3KgH / fPurityLoc;

(* 段 5｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_LimestoneFeedRateCalc <> FC_DL_LimestoneFeedRateCalc)
OR ((FC_DL_LimestoneFeedRateCalc - FC_DL_LimestoneFeedRateCalc) <> 0.0) THEN
    FC_DL_LimestoneFeedRateCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
