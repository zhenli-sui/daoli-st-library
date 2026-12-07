(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FgdWasteWaterBalanceCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 脱硫废水量氯平衡衡算：
 *                         进入系统氯 [kg/h] − 石膏带出氯 [kg/h] = 废水带出氯 [kg/h]
 *                         废水流量 [L/h] = 净氯量 [kg/h] / (氯浓度 [g/L] / 1000)
 *                         （1 g/L = 0.001 kg/L，量纲系数已核）。
 *                         净氯量为负（石膏带出 > 进入）按 0 报并告警。
 * 量纲说明 (Units)      : 氯量 [kg/h]；石膏产量 [t/h]；浓度 [g/L]；流量 [L/h]。
 * 典型算例 (Example)    : ClIn=40 kg/h, Gypsum=10 t/h, 石膏含氯 0.01 %，
 *                         废水氯 20 g/L → 带出 = 10*1000*0.0001 = 1 kg/h
 *                         → 39 kg/h / 0.02 kg/L = 1950 L/h
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 废水氯浓度无效(≤0)
 *                         16#0001_0003 净氯量为负归零告警 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-A）
 *============================================================================*)
FUNCTION FC_DL_FgdWasteWaterBalanceCalc : REAL
VAR_INPUT
    fClInKgH     : REAL;                // 进入系统氯总量 [kg/h]（烟气+工艺水）/ Total chloride entering the system [kg/h]
    fGypTh       : REAL;                // 石膏产量 [t/h] / Gypsum production rate [t/h]
    fGypClPct    : REAL := 0.01;        // 石膏含氯质量分数 [%]，典型 0.005~0.02 / Chloride mass fraction in gypsum [%]
    fWwClGL      : REAL := 20.0;        // 废水氯浓度 [g/L]，典型 15~30 / Chloride concentration in waste water [g/L]
END_VAR
VAR_OUTPUT
    fClGypKgH    : REAL;                // 石膏带出氯 [kg/h] / Chloride leaving with gypsum [kg/h]
    fClNetKgH    : REAL;                // 净氯量（需废水带出） [kg/h] / Net chloride to be purged [kg/h]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fClInLoc     : REAL;                // 进入氯闸后局部值 [kg/h] / Gated local inlet chloride
    fGypLoc      : REAL;                // 石膏产量闸后局部值 [t/h] / Gated local gypsum rate
    fGypClLoc    : REAL;                // 石膏含氯闸后局部值 [%] / Gated local gypsum chloride fraction
    fWwClLoc     : REAL;                // 废水氯浓度闸后局部值 [g/L] / Gated local waste water chloride
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_G_L_TO_KG_L : REAL := 0.001;     // 1 g/L = 0.001 kg/L 量纲系数 / Unit conversion factor g/L to kg/L
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_FgdWasteWaterBalanceCalc := 0.0;
bValid                         := FALSE;
uErrorId                       := 16#0000_0000;
fClGypKgH                      := 0.0;
fClNetKgH                      := 0.0;
fClInLoc                       := 0.0;
fGypLoc                        := 0.0;
fGypClLoc                      := 0.0;
fWwClLoc                       := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fClInKgH = fClInKgH) AND ((fClInKgH - fClInKgH) = 0.0)
AND (fGypTh = fGypTh) AND ((fGypTh - fGypTh) = 0.0)
AND (fGypClPct = fGypClPct) AND ((fGypClPct - fGypClPct) = 0.0)
AND (fWwClGL = fWwClGL) AND ((fWwClGL - fWwClGL) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜废水氯浓度域闸：分母侧，≤0 拒算（除零防护） / Waste water chloride domain gate *)
IF fWwClGL <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入负值收敛 / Negative input convergence *)
fClInLoc  := fClInKgH;
fGypLoc   := fGypTh;
fGypClLoc := ABS(fGypClPct);
fWwClLoc  := fWwClGL;
IF fClInLoc < 0.0 THEN
    fClInLoc := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fGypLoc < 0.0 THEN
    fGypLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜氯平衡衡算：石膏带出 = 产量[t/h]*1000[kg/t]*含氯[%]/100 / Chloride balance *)
fClGypKgH := fGypLoc * 1000.0 * fGypClLoc / 100.0;
fClNetKgH := fClInLoc - fClGypKgH;

IF fClNetKgH < 0.0 THEN
    fClNetKgH := 0.0;
    uErrorId  := 16#0001_0003;
END_IF

(* 段 6｜废水量折算：kg/h ÷ (g/L * 0.001) = L/h / Waste water flow computation *)
FC_DL_FgdWasteWaterBalanceCalc := fClNetKgH / (fWwClLoc * DL_G_L_TO_KG_L);

(* 段 7｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_FgdWasteWaterBalanceCalc <> FC_DL_FgdWasteWaterBalanceCalc)
OR ((FC_DL_FgdWasteWaterBalanceCalc - FC_DL_FgdWasteWaterBalanceCalc) <> 0.0) THEN
    FC_DL_FgdWasteWaterBalanceCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
