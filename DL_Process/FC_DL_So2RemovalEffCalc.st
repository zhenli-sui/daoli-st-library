(*==============================================================================
 * 组件名称 (Component)  : FC_DL_So2RemovalEffCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 湿法脱硫效率计算：eff = (1 - Out/In) * 100 [%]。
 *                         入口浓度 ≤0 视为测量无效拒算；出口 > 入口时效率归 0
 *                         并告警（测量倒挂），不输出负效率。
 * 量纲说明 (Units)      : 浓度 [mg/Nm³]；效率 [%]。
 * 典型算例 (Example)    : In=3000, Out=150 → (1 - 0.05)*100 = 95.0 %
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 入口浓度无效(≤0)
 *                         16#0001_0003 出口>入口倒挂钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-A）
 *============================================================================*)
FUNCTION FC_DL_So2RemovalEffCalc : REAL
VAR_INPUT
    fInMgNm3   : REAL;                  // 入口 SO2 浓度 [mg/Nm³] / Inlet SO2 concentration [mg/Nm3]
    fOutMgNm3  : REAL;                  // 出口 SO2 浓度 [mg/Nm³] / Outlet SO2 concentration [mg/Nm3]
END_VAR
VAR_OUTPUT
    fRatio     : REAL;                  // 出/入浓度比 [-] / Outlet-to-inlet concentration ratio
    bValid     : BOOL;                  // 本拍输出有效 / Output valid this cycle
    uErrorId   : UDINT;                 // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fOutLoc    : REAL;                  // 出口浓度局部副本（闸后） [mg/Nm³] / Gated local copy of outlet concentration
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_So2RemovalEffCalc := 0.0;
bValid                  := FALSE;
uErrorId                := 16#0000_0000;
fRatio                  := 0.0;
fOutLoc                 := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fInMgNm3 = fInMgNm3) AND ((fInMgNm3 - fInMgNm3) = 0.0)
AND (fOutMgNm3 = fOutMgNm3) AND ((fOutMgNm3 - fOutMgNm3) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜入口浓度域闸：≤0 时分母无效拒算（除零防护） / Inlet domain gate, divisor protection *)
IF fInMgNm3 <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜出口负值收敛：负读数按 0 处理并告警 / Negative outlet clamped to zero with warning *)
fOutLoc := fOutMgNm3;
IF fOutLoc < 0.0 THEN
    fOutLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜效率计算（判据与出口同源 fOutLoc，禁先夹量程再判超限） / Efficiency computation *)
fRatio := fOutLoc / fInMgNm3;
FC_DL_So2RemovalEffCalc := (1.0 - fRatio) * 100.0;

IF fRatio > 1.0 THEN
    FC_DL_So2RemovalEffCalc := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_So2RemovalEffCalc <> FC_DL_So2RemovalEffCalc)
OR ((FC_DL_So2RemovalEffCalc - FC_DL_So2RemovalEffCalc) <> 0.0) THEN
    FC_DL_So2RemovalEffCalc := 0.0;
    fRatio := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
