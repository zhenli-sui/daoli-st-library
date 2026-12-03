(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LimestoneDissolutionCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 石灰石浆液溶解速率估算，温度/pH/粒径三重修正：
 *                         fRate = fKBase * (1 + fKT*(T - 25)) * (1 - fKPh*(pH - 5.5))
 *                                * (fD50Ref / D50)
 *                         温度升高溶解加快；pH 高于中性点溶解受抑；粒径越小比表面
 *                         积越大溶解越快（以 D50 参考粒径比折算）。
 * 量纲说明 (Units)      : 温度 [°C]；pH 无量纲；粒径 [µm]；速率 [g/(m²·h)]。
 *                         1 µm = 0.001 mm（本件内部不换算长度，仅比值使用）。
 * 典型算例 (Example)    : fKBase=100, T=50(因子 1.5), pH=5.0(因子 1.175),
 *                         D50=45=参考值 → 100*1.5*1.175*1.0 = 176.25 g/(m²·h)
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 粒径无效(≤0)
 *                         16#0001_0003 修正因子越域钳位
 *                         16#0001_0004 结果非有限兜底（出口闸）
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值 0.0
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-A）
 *============================================================================*)
FUNCTION FC_DL_LimestoneDissolutionCalc : REAL
VAR_INPUT
    fTempC     : REAL;                  // 浆液温度 [°C]，典型 45~55 / Slurry temperature [degC]
    fPh        : REAL;                  // 浆液 pH，典型 4.5~6.0 / Slurry pH, dimensionless
    fD50Um     : REAL;                  // 石灰石中位粒径 [µm]，典型 20~60 / Median grain size [um]
    fKBase     : REAL := 100.0;         // 基准溶解速率 [g/(m²·h)]，25°C/pH5.5/D50=45 时 / Base dissolution rate
    fKT        : REAL := 0.02;          // 温度系数 [1/°C]，每升温 1°C 速率增量比 / Temperature coefficient [1/degC]
    fKPh       : REAL := 0.35;          // pH 系数 [1/pH]，pH 每偏离 5.5 一个单位的速率衰减比 / pH coefficient
    fD50RefUm  : REAL := 45.0;          // 参考中位粒径 [µm]，与 fKBase 标定配套 / Reference grain size [um]
END_VAR
VAR_OUTPUT
    fTempFac   : REAL;                  // 温度修正因子 [-] / Temperature correction factor
    fPhFac     : REAL;                  // pH 修正因子 [-] / pH correction factor
    fSizeFac   : REAL;                  // 粒径修正因子 [-] / Grain size correction factor
    bValid     : BOOL;                  // 本拍输出有效 / Output valid this cycle
    uErrorId   : UDINT;                 // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fD50UmLoc  : REAL;                  // 粒径局部副本（闸后安全值） [µm] / Local copy of grain size after gate
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS   : REAL := 1.0E-6;    // 浮点判零容差 / Float zero tolerance
    DL_FAC_MIN     : REAL := 0.1;       // 各修正因子下限 [-] / Minimum correction factor
    DL_FAC_MAX     : REAL := 3.0;       // 各修正因子上限 [-] / Maximum correction factor
END_VAR

(* 段 1｜安全预置：出口安全值 0.0，bValid 预清 / Safe preset *)
FC_DL_LimestoneDissolutionCalc := 0.0;
bValid                         := FALSE;
uErrorId                       := 16#0000_0000;
fTempFac                       := 0.0;
fPhFac                         := 0.0;
fSizeFac                       := 0.0;
fD50UmLoc                      := fD50RefUm;

(* 段 2｜非有限闸（R19 入参集）：覆盖全部 REAL 入参 / Non-finite gate over all REAL inputs *)
IF (fTempC = fTempC) AND ((fTempC - fTempC) = 0.0)
AND (fPh = fPh) AND ((fPh - fPh) = 0.0)
AND (fD50Um = fD50Um) AND ((fD50Um - fD50Um) = 0.0)
AND (fKBase = fKBase) AND ((fKBase - fKBase) = 0.0)
AND (fKT = fKT) AND ((fKT - fKT) = 0.0)
AND (fKPh = fKPh) AND ((fKPh - fKPh) = 0.0)
AND (fD50RefUm = fD50RefUm) AND ((fD50RefUm - fD50RefUm) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜粒径域闸：≤0 判无效，直接拒算（除法安全） / Grain size domain gate *)
IF fD50Um <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF
IF fD50RefUm <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF
fD50UmLoc := LIMIT(DL_FAC_MIN * fD50RefUm, fD50Um, fD50RefUm * 100.0);

(* 段 4｜三重修正因子计算并钳位 / Compute and clamp the three correction factors *)
fTempFac := 1.0 + fKT * (fTempC - 25.0);
fPhFac   := 1.0 - fKPh * (fPh - 5.5);
fSizeFac := fD50RefUm / fD50UmLoc;

IF (fTempFac < DL_FAC_MIN) OR (fTempFac > DL_FAC_MAX)
OR (fPhFac < DL_FAC_MIN) OR (fPhFac > DL_FAC_MAX)
OR (fSizeFac < DL_FAC_MIN) OR (fSizeFac > DL_FAC_MAX) THEN
    uErrorId := 16#0001_0003;
END_IF
fTempFac := LIMIT(DL_FAC_MIN, fTempFac, DL_FAC_MAX);
fPhFac   := LIMIT(DL_FAC_MIN, fPhFac, DL_FAC_MAX);
fSizeFac := LIMIT(DL_FAC_MIN, fSizeFac, DL_FAC_MAX);

(* 段 5｜合成速率 / Compose the dissolution rate *)
FC_DL_LimestoneDissolutionCalc := fKBase * fTempFac * fPhFac * fSizeFac;

(* 段 6｜出口非有限闸（R19 出口集）：结果兜底写安全值 0.0 / Exit non-finite gate *)
IF (FC_DL_LimestoneDissolutionCalc <> FC_DL_LimestoneDissolutionCalc)
OR ((FC_DL_LimestoneDissolutionCalc - FC_DL_LimestoneDissolutionCalc) <> 0.0) THEN
    FC_DL_LimestoneDissolutionCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

(* 段 7｜速率负值收敛：物理上速率非负 / Negative rate convergence *)
IF FC_DL_LimestoneDissolutionCalc < 0.0 THEN
    FC_DL_LimestoneDissolutionCalc := 0.0;
END_IF

bValid := TRUE;
END_FUNCTION
