(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FgdRemovalMarginCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 排放裕度计算（族 A 微型参数化骨架）：
 *                         margin [mg/Nm³] = 限值 - 出口实测
 *                         marginPct [%]   = margin / 限值 * 100
 *                         负裕度 = 超标（bMarginOk = FALSE），裕度如实输出负值
 *                         不饱和（如实报告超标幅度，不伪装合规）。
 * 量纲说明 (Units)      : 浓度 [mg/Nm³]；裕度 [mg/Nm³] 与 [%]。
 * 典型算例 (Example)    : Limit=35, Out=28 → margin = 7.0 mg/Nm³，Pct = 20.0 %
 * 溯源     (Origin)     : clean-room 自研（族 A 微型参数化骨架派生）
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 限值无效(≤0)
 *                         16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-A2 微型参数化）
 *============================================================================*)
FUNCTION FC_DL_FgdRemovalMarginCalc : REAL
VAR_INPUT
    fLimitMgNm3  : REAL;                // SO2 排放限值 [mg/Nm³] / SO2 emission limit [mg/Nm3]
    fOutActMgNm3 : REAL;                // 出口实测 SO2 浓度 [mg/Nm³] / Measured outlet SO2 [mg/Nm3]
END_VAR
VAR_OUTPUT
    fMarginPct   : REAL;                // 裕度百分比（负值即超标） [%] / Margin percentage, negative means exceed
    bMarginOk    : BOOL;                // 裕度非负（未超标） / Margin non-negative, not exceeding
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fLimitLoc    : REAL;                // 限值闸后局部值 [mg/Nm³] / Gated local limit
    fOutLoc      : REAL;                // 出口实测闸后局部值 [mg/Nm³] / Gated local outlet value
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
END_VAR

(* 段 1｜安全预置：安全侧 = 判超标 / Safe preset: fail-safe means exceeding *)
FC_DL_FgdRemovalMarginCalc := 0.0;
bValid                     := FALSE;
uErrorId                   := 16#0000_0000;
fMarginPct                 := 0.0;
bMarginOk                  := FALSE;
fLimitLoc                  := 0.0;
fOutLoc                    := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fLimitMgNm3 = fLimitMgNm3) AND ((fLimitMgNm3 - fLimitMgNm3) = 0.0)
AND (fOutActMgNm3 = fOutActMgNm3) AND ((fOutActMgNm3 - fOutActMgNm3) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜限值域闸：≤0 拒算（百分比分母除零防护） / Limit domain gate, percentage divisor protection *)
IF fLimitMgNm3 <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF
fLimitLoc := fLimitMgNm3;
fOutLoc   := fOutActMgNm3;
IF fOutLoc < 0.0 THEN
    fOutLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 4｜裕度计算（判据与出口同源） / Margin computation *)
FC_DL_FgdRemovalMarginCalc := fLimitLoc - fOutLoc;
fMarginPct := FC_DL_FgdRemovalMarginCalc / fLimitLoc * 100.0;
bMarginOk  := FC_DL_FgdRemovalMarginCalc >= 0.0;

(* 段 5｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_FgdRemovalMarginCalc <> FC_DL_FgdRemovalMarginCalc)
OR ((FC_DL_FgdRemovalMarginCalc - FC_DL_FgdRemovalMarginCalc) <> 0.0) THEN
    FC_DL_FgdRemovalMarginCalc := 0.0;
    fMarginPct := 0.0;
    bMarginOk  := FALSE;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
