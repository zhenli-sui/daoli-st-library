(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GreenLiquorSulfidityCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 绿液硫化度与还原硫分配核算。两出口：
 *                         ① 硫化度 —— Na2S 占（NaOH + Na2S）有效碱的百分比。硫化度直接
 *                            决定蒸煮脱木素的选择性：硫化度偏低木素脱除不充分、浆料卡伯值
 *                            偏高；偏高则碱耗上升且产生恶臭硫化物，工艺窗口通常 20 ~ 35 %；
 *                         ② 还原硫 —— 由 Na2S 折算的还原态硫占总有效碱的份额，供硫平衡
 *                            核算与臭气治理负荷评估。
 *                         滴定总量用于交叉核对（在线分析的两路之和应等于总滴定值），
 *                         偏差过大说明分析仪或取样管线出了问题。
 * 入参表 (Inputs)       : fNa2s      硫化钠浓度（以 Na2O 计）[g/L] 典型 25.0
 *                         fNaoh      氢氧化钠浓度（以 Na2O 计）[g/L] 典型 75.0
 *                         fTotalTitre 总滴定有效碱 [g/L] 典型 100.0
 * 出参表 (Outputs)      : fSulfidityPct 硫化度 [%] ｜ fRedSulfur 还原硫份额 [%] ｜ bValid
 * 单位 (Units)          : 浓度 [g/L] ｜ 硫化度与份额 [%] ｜ 硫折算系数 [-]
 * 手算算例 (Example)    : fNa2s = 25.0 g/L，fNaoh = 75.0 g/L，fTotalTitre = 100.0 g/L
 *                         常数：还原硫折算系数 0.4108，一致性容差 2.0 g/L
 *                         ① 有效碱合计 = 75.0 + 25.0 = 100.0000 g/L
 *                         ② 硫化度 = 25.0 / 100.0 x 100.0 = 25.0000 %
 *                         ③ 还原硫 = 25.0 x 0.4108 / 100.0 x 100.0 = 10.2700 %
 *                         ④ 滴定偏差 = 100.0 - 100.0 = 0.0000 g/L <= 2.0 → 域闸通过
 *                         ⑤ bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 有效碱合计过小（< 0.5 g/L）/
 *                         滴定偏差超容差 / 出口非有限，均置 bValid = FALSE 且两出口改写
 *                         安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个实型入参 ∪ 4 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 有效碱合计先钳到
 *                         >= 0.5 g/L 再作分母
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F4 族 38/40
 *============================================================================*)
FUNCTION FC_DL_GreenLiquorSulfidityCalc : BOOL
VAR_INPUT
    fNa2s      : LREAL;   // 硫化钠浓度（以 Na2O 计）[g/L] / Sodium sulphide [g per litre as Na2O]
    fNaoh      : LREAL;   // 氢氧化钠浓度（以 Na2O 计）[g/L] / Sodium hydroxide [g per litre as Na2O]
    fTotalTitre: LREAL;   // 总滴定有效碱 [g/L] / Total titrated effective alkali [g per litre]
END_VAR
VAR_OUTPUT
    fSulfidityPct : LREAL;   // 硫化度 [%] / Sulphidity [percent]
    fRedSulfur    : LREAL;   // 还原硫份额 [%] / Reduced sulphur share [percent]
    bValid        : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fTotal  : LREAL := 0.0;   // 有效碱合计 [g/L] / Total effective alkali [g per litre]
    _fDen    : LREAL := 0.0;   // 分母副本（已钳定）[g/L] / Clamped denominator [g per litre]
    _fSulf   : LREAL := 0.0;   // 硫化度意图 [%] / Sulphidity intent [percent]
    _fRedS   : LREAL := 0.0;   // 还原硫意图 [%] / Reduced sulphur intent [percent]
    _fDev    : LREAL := 0.0;   // 滴定偏差 [g/L] / Titration deviation [g per litre]
    _bFin    : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom    : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bMid    : BOOL := FALSE;  // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut    : BOOL := FALSE;  // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_GLR_S_K     : LREAL := 0.4108;  // 还原硫折算系数 [-] / Reduced sulphur factor
    DL_GLR_TOL     : LREAL := 2.0;     // 一致性容差 [g/L] / Consistency tolerance [g per litre]
    DL_GLR_EQ_FLOOR: LREAL := 0.5;     // 有效碱分母保护下限 [g/L] / Effective alkali floor
    DL_GLR_PCT     : LREAL := 100.0;   // 百分数换算基数 [%] / Percent conversion base
    DL_GLR_C_MAX   : LREAL := 300.0;   // 单组分浓度量程上限 [g/L] / Component concentration ceiling
    DL_GLR_T_MAX   : LREAL := 600.0;   // 总滴定量程上限 [g/L] / Total titre ceiling
    DL_GLR_ZERO    : LREAL := 0.0;     // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：硫化度不得以污染值参与蒸煮配碱（R19） ---*)
fSulfidityPct := 0.0;   // 硫化度安全值 [%] / Safe sulphidity
fRedSulfur    := 0.0;   // 还原硫安全值 [%] / Safe reduced sulphur
bValid        := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fNa2s <> fNa2s) OR ((fNa2s - fNa2s) <> (fNa2s - fNa2s)) THEN _bFin := FALSE; END_IF
IF (fNaoh <> fNaoh) OR ((fNaoh - fNaoh) <> (fNaoh - fNaoh)) THEN _bFin := FALSE; END_IF
IF (fTotalTitre <> fTotalTitre) OR ((fTotalTitre - fTotalTitre) <> (fTotalTitre - fTotalTitre)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜意图计算一：有效碱合计与硫化度（分母已钳定） ---*)
_fTotal := fNaoh + fNa2s;
_fDen   := _fTotal;
IF _fDen < DL_GLR_EQ_FLOOR THEN _fDen := DL_GLR_EQ_FLOOR; END_IF   // R4 除零保护
_fSulf  := fNa2s * DL_GLR_PCT / _fDen;
_fSulf  := LIMIT(DL_GLR_ZERO, _fSulf, DL_GLR_PCT);

(*--- 段 3｜意图计算二：还原硫份额与滴定偏差 ---*)
_fRedS := fNa2s * DL_GLR_S_K / DL_GLR_PCT * DL_GLR_PCT;   // 折算系数直接作用，单位自洽
_fRedS := LIMIT(DL_GLR_ZERO, _fRedS, DL_GLR_PCT);
_fDev  := fTotalTitre - _fTotal;

(*--- 段 4｜组态域闸：浓度、滴定总量与一致性偏差必须落域 ---*)
_bDom := TRUE;
IF (fNa2s < DL_GLR_ZERO) OR (fNa2s > DL_GLR_C_MAX) THEN _bDom := FALSE; END_IF
IF (fNaoh < DL_GLR_ZERO) OR (fNaoh > DL_GLR_C_MAX) THEN _bDom := FALSE; END_IF
IF (fTotalTitre <= DL_GLR_ZERO) OR (fTotalTitre > DL_GLR_T_MAX) THEN _bDom := FALSE; END_IF
IF ABS(_fDev) > DL_GLR_TOL THEN _bDom := FALSE; END_IF

(*--- 段 5｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fTotal <> _fTotal) OR ((_fTotal - _fTotal) <> (_fTotal - _fTotal)) THEN _bMid := FALSE; END_IF
IF (_fSulf <> _fSulf) OR ((_fSulf - _fSulf) <> (_fSulf - _fSulf)) THEN _bMid := FALSE; END_IF
IF (_fRedS <> _fRedS) OR ((_fRedS - _fRedS) <> (_fRedS - _fRedS)) THEN _bMid := FALSE; END_IF
IF (_fDev <> _fDev) OR ((_fDev - _fDev) <> (_fDev - _fDev)) THEN _bMid := FALSE; END_IF

(*--- 段 6｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fSulf <> _fSulf) OR ((_fSulf - _fSulf) <> (_fSulf - _fSulf)) THEN _bOut := FALSE; END_IF
IF (_fRedS <> _fRedS) OR ((_fRedS - _fRedS) <> (_fRedS - _fRedS)) THEN _bOut := FALSE; END_IF

(*--- 段 7｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fSulfidityPct := LIMIT(DL_GLR_ZERO, _fSulf, DL_GLR_PCT);   // 硫化度限幅下发
    fRedSulfur    := LIMIT(DL_GLR_ZERO, _fRedS, DL_GLR_PCT);   // 还原硫限幅下发
    bValid        := TRUE;                                     // 本拍结果可信
    FC_DL_GreenLiquorSulfidityCalc := TRUE;                     // 返回值同步置 TRUE
ELSE
    fSulfidityPct := 0.0;   // 故障安全值：硫化度报零 [%] / Fail-safe zero
    fRedSulfur    := 0.0;   // 故障安全值：还原硫报零，臭气治理按保守负荷运行 [%]
    bValid        := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_GreenLiquorSulfidityCalc := FALSE;                    // 返回值同步置 FALSE
END_IF;
END_FUNCTION
