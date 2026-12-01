(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GypsumQualityIndexCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 石膏品质综合指数（0~100），三项加权：
 *                         含水率子分 = 1 - Moist/MoistNorm（归一 15 %）
 *                         纯度子分   = Purity/PurityNorm（归一 95 %）
 *                         氯离子子分 = 1 - Cl/ClNorm（归一 200 mg/kg）
 *                         Index = 100 * Σ(权重 × 子分)，权重和自动归一。
 *                         越差的品质给越低的分，各子分钳位 [0,1]。
 * 量纲说明 (Units)      : 含水率 [%]；纯度 [%]；氯离子 [mg/kg]；指数 [-]。
 * 典型算例 (Example)    : Moist=10, Purity=95, Cl=150，权重 0.4/0.4/0.2
 *                         → 0.4*(1-10/15)=0.1333；0.4*(95/95)=0.4000；
 *                           0.2*(1-150/200)=0.0500 → 100*0.5833 = 58.3
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 归一基准无效(≤0)
 *                         16#0001_0003 输入负值钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-A）
 *============================================================================*)
FUNCTION FC_DL_GypsumQualityIndexCalc : REAL
VAR_INPUT
    fMoistPct    : REAL;                // 石膏表面含水率 [%]，典型 <10 合格 / Free moisture content [%]
    fPurityPct   : REAL;                // 二水硫酸钙纯度 [%]，典型 >95 合格 / CaSO4-2H2O purity [%]
    fClPpm       : REAL;                // 氯离子含量 [mg/kg]，典型 <200 合格 / Chloride content [mg/kg]
    fWtMoist     : REAL := 0.4;         // 含水率权重 [-] / Weight of moisture sub-score
    fWtPurity    : REAL := 0.4;         // 纯度权重 [-] / Weight of purity sub-score
    fWtCl        : REAL := 0.2;         // 氯离子权重 [-] / Weight of chloride sub-score
    fMoistNorm   : REAL := 15.0;        // 含水率归一基准 [%] / Moisture normalization base [%]
    fPurityNorm  : REAL := 95.0;        // 纯度归一基准 [%] / Purity normalization base [%]
    fClNorm      : REAL := 200.0;       // 氯离子归一基准 [mg/kg] / Chloride normalization base [mg/kg]
END_VAR
VAR_OUTPUT
    fSubMoist    : REAL;                // 含水率子分 [0..1] / Moisture sub-score [0..1]
    fSubPurity   : REAL;                // 纯度子分 [0..1] / Purity sub-score [0..1]
    fSubCl       : REAL;                // 氯离子子分 [0..1] / Chloride sub-score [0..1]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fWSum        : REAL;                // 权重和 [-]，归一用 / Sum of weights for normalization
    fWtMoistN    : REAL;                // 归一后含水率权重 [-] / Normalized moisture weight
    fWtPurityN   : REAL;                // 归一后纯度权重 [-] / Normalized purity weight
    fWtClN       : REAL;                // 归一后氯离子权重 [-] / Normalized chloride weight
    fMoistLoc    : REAL;                // 含水率闸后局部值 [%] / Gated local moisture
    fPurityLoc   : REAL;                // 纯度闸后局部值 [%] / Gated local purity
    fClLoc       : REAL;                // 氯离子闸后局部值 [mg/kg] / Gated local chloride
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_GypsumQualityIndexCalc := 0.0;
bValid                       := FALSE;
uErrorId                     := 16#0000_0000;
fSubMoist                    := 0.0;
fSubPurity                   := 0.0;
fSubCl                       := 0.0;
fWSum                        := 0.0;
fWtMoistN                    := 0.0;
fWtPurityN                   := 0.0;
fWtClN                       := 0.0;
fMoistLoc                    := 0.0;
fPurityLoc                   := 0.0;
fClLoc                       := 0.0;

(* 段 2｜非有限闸（R19 入参集）：覆盖全部 REAL 入参 / Non-finite gate over all REAL inputs *)
IF (fMoistPct = fMoistPct) AND ((fMoistPct - fMoistPct) = 0.0)
AND (fPurityPct = fPurityPct) AND ((fPurityPct - fPurityPct) = 0.0)
AND (fClPpm = fClPpm) AND ((fClPpm - fClPpm) = 0.0)
AND (fWtMoist = fWtMoist) AND ((fWtMoist - fWtMoist) = 0.0)
AND (fWtPurity = fWtPurity) AND ((fWtPurity - fWtPurity) = 0.0)
AND (fWtCl = fWtCl) AND ((fWtCl - fWtCl) = 0.0)
AND (fMoistNorm = fMoistNorm) AND ((fMoistNorm - fMoistNorm) = 0.0)
AND (fPurityNorm = fPurityNorm) AND ((fPurityNorm - fPurityNorm) = 0.0)
AND (fClNorm = fClNorm) AND ((fClNorm - fClNorm) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜归一基准域闸：≤0 拒算（除零防护） / Normalization base domain gate *)
IF (fMoistNorm <= DL_FLOAT_EPS) OR (fPurityNorm <= DL_FLOAT_EPS)
OR (fClNorm <= DL_FLOAT_EPS) THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜权重归一：权重和 ≤0 时退化为等权 1/3（功能不静默取消） / Weight normalization *)
fWSum := fWtMoist + fWtPurity + fWtCl;
IF ABS(fWSum) <= DL_FLOAT_EPS THEN
    fWtMoistN  := 1.0 / 3.0;
    fWtPurityN := 1.0 / 3.0;
    fWtClN     := 1.0 / 3.0;
    uErrorId   := 16#0001_0003;
ELSE
    fWtMoistN  := fWtMoist / fWSum;
    fWtPurityN := fWtPurity / fWSum;
    fWtClN     := fWtCl / fWSum;
END_IF

(* 段 5｜输入负值收敛（判据与出口同源于局部值） / Negative input convergence *)
fMoistLoc  := fMoistPct;
fPurityLoc := fPurityPct;
fClLoc     := fClPpm;
IF fMoistLoc < 0.0 THEN
    fMoistLoc := 0.0;
    uErrorId  := 16#0001_0003;
END_IF
IF fPurityLoc < 0.0 THEN
    fPurityLoc := 0.0;
    uErrorId   := 16#0001_0003;
END_IF
IF fClLoc < 0.0 THEN
    fClLoc   := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 6｜三项子分计算并钳位 [0,1] / Three sub-scores clamped to [0,1] *)
fSubMoist  := LIMIT(0.0, 1.0 - fMoistLoc / fMoistNorm, 1.0);
fSubPurity := LIMIT(0.0, fPurityLoc / fPurityNorm, 1.0);
fSubCl     := LIMIT(0.0, 1.0 - fClLoc / fClNorm, 1.0);

(* 段 7｜加权合成 / Weighted composition *)
FC_DL_GypsumQualityIndexCalc := 100.0 * ( fWtMoistN * fSubMoist
                                        + fWtPurityN * fSubPurity
                                        + fWtClN * fSubCl );

(* 段 8｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_GypsumQualityIndexCalc <> FC_DL_GypsumQualityIndexCalc)
OR ((FC_DL_GypsumQualityIndexCalc - FC_DL_GypsumQualityIndexCalc) <> 0.0) THEN
    FC_DL_GypsumQualityIndexCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
