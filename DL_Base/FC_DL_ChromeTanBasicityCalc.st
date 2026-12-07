(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChromeTanBasicityCalc
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 铬鞣液碱度目标下的纯碱与还原糖配比核算。三出口：
 *                         ① 纯碱投加量 —— 碱度是铬鞣最敏感的工艺参数，碱度偏低鞣制不透、
 *                            革身板硬；偏高则铬络合物迅速交联、粒面粗皱甚至过鞣。故必须
 *                            按铬量与目标碱度精确反算纯碱当量，并按投加效率修正；
 *                         ② 还原糖投加量 —— 糖用于把六价铬还原并调节碱度上升速率，
 *                            与纯碱按固定比例配比；
 *                         ③ 实际碱度 —— 由实际投加量反算，供投加完成后回读核对，若与目标
 *                            偏差过大说明称量或称重环节出错。
 * 入参表 (Inputs)       : fCr2o3     液中三氧化二铬含量 [%] 典型 4.0
 *                         fBasicitySp 目标碱度 [%] 典型 40.0
 *                         fLiquorVol  浴液体积 [m3] 典型 10.0
 * 出参表 (Outputs)      : fSodaDose 纯碱投加量 [kg] ｜ fSugarDose 还原糖投加量 [kg] ｜
 *                         fBasicityAct 实际碱度 [%] ｜ bValid 结果可信 [-]
 * 单位 (Units)          : 含量与碱度 [%] ｜ 体积 [m3] ｜ 质量 [kg] ｜
 *                         纯碱当量系数 [kg/kg] ｜ 投加效率 [-] ｜ 糖碱比 [-]
 * 手算算例 (Example)    : fCr2o3 = 4.0 %，fBasicitySp = 40.0 %，fLiquorVol = 10.0 m3
 *                         常数：浴液密度 1000.0 kg/m3，纯碱当量系数 0.90 kg/kg，
 *                         投加效率 0.96，糖碱比 0.25
 *                         ① 铬量 = 10.0 x 1000.0 x 0.04 = 400.0000 kg
 *                         ② 纯碱需求 = 400.0 x 0.90 x (40.0 / 100.0) = 144.0000 kg
 *                         ③ 纯碱投加 = 144.0 / 0.96 = 150.0000 kg
 *                         ④ 还原糖 = 150.0 x 0.25 = 37.5000 kg
 *                         ⑤ 实际碱度 = 150.0 / (400.0 x 0.90) x 100.0 = 41.6667 %
 *                         ⑥ bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 铬量过小（< 1.0 kg）/
 *                         体积与含量越域 / 出口非有限，均置 bValid = FALSE 且三个出口改写
 *                         安全值 0.0（不投加任何药剂，避免过鞣）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个实型入参 ∪ 5 个中间量 ∪ 3 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 铬量先钳到
 *                         >= 1.0 kg 再作分母，投加效率为常量 0.96
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F5 族 41/44
 *============================================================================*)
FUNCTION FC_DL_ChromeTanBasicityCalc : BOOL
VAR_INPUT
    fCr2o3      : LREAL;   // 液中三氧化二铬含量 [%] / Chromium oxide content in liquor [percent]
    fBasicitySp : LREAL;   // 目标碱度 [%] / Target basicity [percent]
    fLiquorVol  : LREAL;   // 浴液体积 [m3] / Bath volume [m3]
END_VAR
VAR_OUTPUT
    fSodaDose    : LREAL;   // 纯碱投加量 [kg] / Soda ash dose [kg]
    fSugarDose   : LREAL;   // 还原糖投加量 [kg] / Reducing sugar dose [kg]
    fBasicityAct : LREAL;   // 实际碱度 [%] / Actual basicity [percent]
    bValid       : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fCrMass  : LREAL := 0.0;   // 铬量 [kg] / Chromium mass [kg]
    _fCrDen   : LREAL := 0.0;   // 铬量分母副本（已钳定）[kg] / Clamped chromium denominator
    _fSodaNeed: LREAL := 0.0;   // 纯碱需求 [kg] / Soda ash demand [kg]
    _fSoda    : LREAL := 0.0;   // 纯碱投加意图 [kg] / Soda ash dose intent [kg]
    _fSugar   : LREAL := 0.0;   // 还原糖投加意图 [kg] / Sugar dose intent [kg]
    _fBasAct  : LREAL := 0.0;   // 实际碱度意图 [%] / Actual basicity intent [percent]
    _bFin     : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bMid     : BOOL := FALSE;  // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut     : BOOL := FALSE;  // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_CTB_RHO     : LREAL := 1000.0;  // 浴液密度 [kg/m3] / Bath density [kg per m3]
    DL_CTB_PCT     : LREAL := 100.0;   // 百分数换算基数 [%] / Percent conversion base
    DL_CTB_SODA_K  : LREAL := 0.90;    // 纯碱当量系数 [kg/kg] / Soda ash equivalent factor
    DL_CTB_ETA     : LREAL := 0.96;    // 投加效率 [-] / Dosing efficiency
    DL_CTB_SUGAR_K : LREAL := 0.25;    // 糖碱比 [-]/1 / Sugar to soda ratio
    DL_CTB_CR_FLOOR: LREAL := 1.0;     // 铬量分母保护下限 [kg] / Chromium mass floor
    DL_CTB_VOL_MIN : LREAL := 0.5;     // 浴液体积下限 [m3] / Bath volume floor
    DL_CTB_VOL_MAX : LREAL := 80.0;    // 浴液体积上限 [m3] / Bath volume ceiling
    DL_CTB_CR_MIN  : LREAL := 0.5;     // 氧化铬含量下限 [%] / Chromium oxide floor
    DL_CTB_CR_MAX  : LREAL := 30.0;    // 氧化铬含量上限 [%] / Chromium oxide ceiling
    DL_CTB_BAS_MIN : LREAL := 0.0;     // 碱度下限 [%] / Basicity floor
    DL_CTB_BAS_MAX : LREAL := 70.0;    // 碱度上限 [%] / Basicity ceiling
    DL_CTB_DOSE_MAX: LREAL := 20000.0; // 投加量量程上限 [kg] / Dose ceiling [kg]
    DL_CTB_ZERO    : LREAL := 0.0;     // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：药剂投加量不得以污染值下发，默认不投加（R19） ---*)
fSodaDose    := 0.0;   // 纯碱安全值：不投加 [kg] / Fail-safe no soda
fSugarDose   := 0.0;   // 还原糖安全值：不投加 [kg] / Fail-safe no sugar
fBasicityAct := 0.0;   // 实际碱度安全值 [%] / Safe actual basicity
bValid       := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fCr2o3 <> fCr2o3) OR ((fCr2o3 - fCr2o3) <> (fCr2o3 - fCr2o3)) THEN _bFin := FALSE; END_IF
IF (fBasicitySp <> fBasicitySp) OR ((fBasicitySp - fBasicitySp) <> (fBasicitySp - fBasicitySp)) THEN _bFin := FALSE; END_IF
IF (fLiquorVol <> fLiquorVol) OR ((fLiquorVol - fLiquorVol) <> (fLiquorVol - fLiquorVol)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：含量、碱度、体积必须落量程 ---*)
_bDom := TRUE;
IF (fCr2o3 < DL_CTB_CR_MIN) OR (fCr2o3 > DL_CTB_CR_MAX) THEN _bDom := FALSE; END_IF
IF (fBasicitySp < DL_CTB_BAS_MIN) OR (fBasicitySp > DL_CTB_BAS_MAX) THEN _bDom := FALSE; END_IF
IF (fLiquorVol < DL_CTB_VOL_MIN) OR (fLiquorVol > DL_CTB_VOL_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：铬量与纯碱需求 ---*)
_fCrMass   := fLiquorVol * DL_CTB_RHO * fCr2o3 / DL_CTB_PCT;   // 除数常量 100.0
_fCrDen    := _fCrMass;
IF _fCrDen < DL_CTB_CR_FLOOR THEN _fCrDen := DL_CTB_CR_FLOOR; END_IF   // R4 除零保护
_fSodaNeed := _fCrMass * DL_CTB_SODA_K * (fBasicitySp / DL_CTB_PCT);

(*--- 段 4｜意图计算二：按投加效率修正得纯碱投加量，糖按固定比例 ---*)
_fSoda  := _fSodaNeed / DL_CTB_ETA;              // 分母常量 0.96
_fSoda  := LIMIT(DL_CTB_ZERO, _fSoda, DL_CTB_DOSE_MAX);
_fSugar := _fSoda * DL_CTB_SUGAR_K;
_fSugar := LIMIT(DL_CTB_ZERO, _fSugar, DL_CTB_DOSE_MAX);

(*--- 段 5｜意图计算三：由实际投加量反算实际碱度（供投加后回读核对） ---*)
_fBasAct := _fSoda * DL_CTB_PCT / (_fCrDen * DL_CTB_SODA_K);
_fBasAct := LIMIT(DL_CTB_BAS_MIN, _fBasAct, DL_CTB_PCT);

(*--- 段 6｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fCrMass <> _fCrMass) OR ((_fCrMass - _fCrMass) <> (_fCrMass - _fCrMass)) THEN _bMid := FALSE; END_IF
IF (_fSodaNeed <> _fSodaNeed) OR ((_fSodaNeed - _fSodaNeed) <> (_fSodaNeed - _fSodaNeed)) THEN _bMid := FALSE; END_IF
IF (_fSoda <> _fSoda) OR ((_fSoda - _fSoda) <> (_fSoda - _fSoda)) THEN _bMid := FALSE; END_IF
IF (_fSugar <> _fSugar) OR ((_fSugar - _fSugar) <> (_fSugar - _fSugar)) THEN _bMid := FALSE; END_IF
IF (_fBasAct <> _fBasAct) OR ((_fBasAct - _fBasAct) <> (_fBasAct - _fBasAct)) THEN _bMid := FALSE; END_IF

(*--- 段 7｜出口量非有限闸：三个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fSoda <> _fSoda) OR ((_fSoda - _fSoda) <> (_fSoda - _fSoda)) THEN _bOut := FALSE; END_IF
IF (_fSugar <> _fSugar) OR ((_fSugar - _fSugar) <> (_fSugar - _fSugar)) THEN _bOut := FALSE; END_IF
IF (_fBasAct <> _fBasAct) OR ((_fBasAct - _fBasAct) <> (_fBasAct - _fBasAct)) THEN _bOut := FALSE; END_IF

(*--- 段 8｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fSodaDose    := LIMIT(DL_CTB_ZERO, _fSoda, DL_CTB_DOSE_MAX);     // 纯碱量限幅下发
    fSugarDose   := LIMIT(DL_CTB_ZERO, _fSugar, DL_CTB_DOSE_MAX);    // 还原糖量限幅下发
    fBasicityAct := LIMIT(DL_CTB_BAS_MIN, _fBasAct, DL_CTB_PCT);     // 实际碱度限幅下发
    bValid       := TRUE;                                           // 本拍结果可信
    FC_DL_ChromeTanBasicityCalc := TRUE;                            // 返回值同步置 TRUE
ELSE
    fSodaDose    := 0.0;   // 故障安全值：不投碱，防过鞣 [kg] / Fail-safe no soda
    fSugarDose   := 0.0;   // 故障安全值：不投糖 [kg] / Fail-safe no sugar
    fBasicityAct := 0.0;   // 故障安全值：碱度报零 [%] / Fail-safe zero
    bValid       := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_ChromeTanBasicityCalc := FALSE;                           // 返回值同步置 FALSE
END_IF;
END_FUNCTION
