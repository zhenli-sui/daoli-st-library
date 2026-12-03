(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FgdOutletSo2LoadCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 出口 SO2 负荷折算（族 A 微型参数化骨架，与入口件同构）：
 *                         干基浓度 = 湿基浓度 * 100 / (100 - H2O 体积%)
 *                         负荷 [kg/h] = 标态流量 [Nm³/h] * 干基浓度 [mg/Nm³] * 1E-6
 *                         出口件独立成件（入口/出口测点采样链路独立，故障归因
 *                         必须分开），不与入口件共用码位语义。
 * 量纲说明 (Units)      : 流量 [Nm³/h]；浓度 [mg/Nm³]；水分 [vol%]；负荷 [kg/h]。
 * 典型算例 (Example)    : Flow=1050000, Wet=35, H2O=10
 *                         → Dry = 35*100/90 = 38.9 mg/Nm³ → 负荷 = 40.8 kg/h
 * 溯源     (Origin)     : clean-room 自研（族 A 微型参数化骨架派生）
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 水分含量无效(≥90%)
 *                         16#0001_0003 输入负值钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-A2 微型参数化）
 *============================================================================*)
FUNCTION FC_DL_FgdOutletSo2LoadCalc : REAL
VAR_INPUT
    fFlowNm3H    : REAL;                // 标态湿基烟气流量（出口测点） [Nm³/h] / Wet flue gas flow at outlet tap [Nm3/h]
    fSo2WetMgNm3 : REAL;                // 湿基 SO2 浓度（出口测点） [mg/Nm³] / Wet-basis SO2 concentration at outlet tap [mg/Nm3]
    fH2oPct      : REAL := 10.0;        // 烟气水分体积分数（出口测点） [%] / Flue gas moisture at outlet tap [vol%]
END_VAR
VAR_OUTPUT
    fSo2DryMgNm3 : REAL;                // 干基 SO2 浓度（出口测点） [mg/Nm³] / Dry-basis SO2 concentration at outlet tap [mg/Nm3]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fH2oLoc      : REAL;                // 水分闸后局部值 [%] / Gated local moisture
    fFlowLoc     : REAL;                // 流量闸后局部值 [Nm³/h] / Gated local flow
    fWetLoc      : REAL;                // 湿基浓度闸后局部值 [mg/Nm³] / Gated local wet concentration
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_MG_TO_KG  : REAL := 1.0E-6;      // 1 mg = 1E-6 kg 量纲系数 / Unit conversion factor mg to kg
    DL_H2O_MAX   : REAL := 90.0;        // 水分体积分数有效上限 [%] / Valid upper bound of moisture
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_FgdOutletSo2LoadCalc := 0.0;
bValid                     := FALSE;
uErrorId                   := 16#0000_0000;
fSo2DryMgNm3               := 0.0;
fH2oLoc                    := 0.0;
fFlowLoc                   := 0.0;
fWetLoc                    := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fFlowNm3H = fFlowNm3H) AND ((fFlowNm3H - fFlowNm3H) = 0.0)
AND (fSo2WetMgNm3 = fSo2WetMgNm3) AND ((fSo2WetMgNm3 - fSo2WetMgNm3) = 0.0)
AND (fH2oPct = fH2oPct) AND ((fH2oPct - fH2oPct) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜水分域闸：≥90 % 折算失真过大拒算（分母 100-H2O 除零防护） / Moisture domain gate *)
IF fH2oPct >= DL_H2O_MAX THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入负值收敛 / Negative input convergence *)
fFlowLoc := fFlowNm3H;
fWetLoc  := fSo2WetMgNm3;
fH2oLoc  := fH2oPct;
IF fFlowLoc < 0.0 THEN
    fFlowLoc := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fWetLoc < 0.0 THEN
    fWetLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fH2oLoc < 0.0 THEN
    fH2oLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜干基折算与负荷计算（判据与出口同源） / Dry-basis conversion and load computation *)
fSo2DryMgNm3 := fWetLoc * 100.0 / (100.0 - fH2oLoc);
FC_DL_FgdOutletSo2LoadCalc := fFlowLoc * fSo2DryMgNm3 * DL_MG_TO_KG;

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_FgdOutletSo2LoadCalc <> FC_DL_FgdOutletSo2LoadCalc)
OR ((FC_DL_FgdOutletSo2LoadCalc - FC_DL_FgdOutletSo2LoadCalc) <> 0.0) THEN
    FC_DL_FgdOutletSo2LoadCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
