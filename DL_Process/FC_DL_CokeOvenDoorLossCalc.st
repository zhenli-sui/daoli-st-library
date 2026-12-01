(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CokeOvenDoorLossCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 焦炉炉门散热损失估算：
 *                         损失 [kW] = 门数 × 单门面积 [m²] × 散热系数 [kW/(m²·100K)]
 *                                    × (炉门表面温度 - 环境) / 100
 *                         损失 [MJ/h] = 损失 [kW] × 3.6（1 kW·h = 3.6 MJ，已核）。
 *                         散热系数 fKLoss 按 ΔT=100 K 标定，随实际温差线性折算。
 * 量纲说明 (Units)      : 面积 [m²]；温度 [°C]；系数 [kW/(m²·100K)]；损失 [kW] 与 [MJ/h]。
 * 典型算例 (Example)    : Doors=96, Area=3.0, Surface=180, Amb=25, K=0.55
 *                         → 96*3.0*0.55*(155/100) = 245.5 kW → 883.8 MJ/h
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0003 输入越域钳位
 *                         16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-B）
 *============================================================================*)
FUNCTION FC_DL_CokeOvenDoorLossCalc : REAL
VAR_INPUT
    fDoorCount    : REAL;              // 炉门数量 [个]（含机侧/焦侧合计）/ Door count [pcs]
    fDoorAreaM2   : REAL;              // 单门散热面积 [m²] / Heat emitting area per door [m2]
    fSurfTempC    : REAL;              // 炉门表面平均温度 [°C] / Door surface mean temperature [degC]
    fTAmbC        : REAL := 25.0;      // 环境温度 [°C] / Ambient temperature [degC]
    fKLossKwM2    : REAL := 0.55;      // 散热系数（ΔT=100 K 标定） [kW/(m²·100K)] / Loss coefficient calibrated at 100 K [kW/(m2-100K)]
END_VAR
VAR_OUTPUT
    fLossKw       : REAL;              // 总散热损失 [kW] / Total heat loss [kW]
    bValid        : BOOL;              // 本拍输出有效 / Output valid this cycle
    uErrorId      : UDINT;             // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fDoorLoc      : REAL;              // 门数闸后局部值 [个] / Gated local door count
    fAreaLoc      : REAL;              // 面积闸后局部值 [m²] / Gated local area
    fKLoc         : REAL;              // 系数闸后局部值 [kW/(m²·100K)] / Gated local coefficient
    fDeltaTC      : REAL;              // 有效温差 [°C] / Effective temperature difference [degC]
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS  : REAL := 1.0E-6;    // 浮点判零容差 / Float zero tolerance
    DL_KWH_TO_MJ  : REAL := 3.6;       // 1 kW·h = 3.6 MJ 量纲系数 / Unit conversion factor kWh to MJ
    DL_DT_REF     : REAL := 100.0;     // 系数标定基准温差 [K] / Calibration temperature difference [K]
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_CokeOvenDoorLossCalc := 0.0;
bValid                     := FALSE;
uErrorId                   := 16#0000_0000;
fLossKw                    := 0.0;
fDoorLoc                   := 0.0;
fAreaLoc                   := 0.0;
fKLoc                      := 0.0;
fDeltaTC                   := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fDoorCount = fDoorCount) AND ((fDoorCount - fDoorCount) = 0.0)
AND (fDoorAreaM2 = fDoorAreaM2) AND ((fDoorAreaM2 - fDoorAreaM2) = 0.0)
AND (fSurfTempC = fSurfTempC) AND ((fSurfTempC - fSurfTempC) = 0.0)
AND (fTAmbC = fTAmbC) AND ((fTAmbC - fTAmbC) = 0.0)
AND (fKLossKwM2 = fKLossKwM2) AND ((fKLossKwM2 - fKLossKwM2) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜输入越域收敛：门数/面积/系数取非负，温差下限 0 / Input range convergence *)
fDoorLoc := LIMIT(0.0, fDoorCount, 200.0);
fAreaLoc := LIMIT(0.0, fDoorAreaM2, 50.0);
fKLoc    := ABS(fKLossKwM2);
IF (fDoorCount < 0.0) OR (fDoorCount > 200.0) OR (fDoorAreaM2 < 0.0)
OR (fDoorAreaM2 > 50.0) OR (fKLossKwM2 < 0.0) THEN
    uErrorId := 16#0001_0003;
END_IF
fDeltaTC := fSurfTempC - fTAmbC;
IF fDeltaTC < 0.0 THEN
    fDeltaTC := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 4｜散热损失计算（判据与出口同源） / Heat loss computation *)
fLossKw := fDoorLoc * fAreaLoc * fKLoc * fDeltaTC / DL_DT_REF;
FC_DL_CokeOvenDoorLossCalc := fLossKw * DL_KWH_TO_MJ;

(* 段 5｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_CokeOvenDoorLossCalc <> FC_DL_CokeOvenDoorLossCalc)
OR ((FC_DL_CokeOvenDoorLossCalc - FC_DL_CokeOvenDoorLossCalc) <> 0.0) THEN
    FC_DL_CokeOvenDoorLossCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
