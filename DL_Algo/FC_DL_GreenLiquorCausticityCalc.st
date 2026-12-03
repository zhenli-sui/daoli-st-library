(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GreenLiquorCausticityCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 苛化度核算（滴定等效碱口径）。单出口：
 *                         苛化度 = OH- 当量 /（OH- 当量 + 2 x CO3-- 当量）x 100，是苛化
 *                         工段最核心的质量指标。苛化度低说明石灰乳投加不足、绿液里还有
 *                         大量碳酸钠未转化，进蒸煮会降低有效碱并加重碱回收负荷；苛化度
 *                         过高则石灰过量，造成管道结垢。在线分析仪给 OH 与 CO3 浓度，
 *                         同时用滴定体积做一次总量核对，两者偏差过大说明分析仪漂移。
 * 入参表 (Inputs)       : fOhConc   氢氧根浓度 [mol/L] 典型 0.8
 *                         fCo3Conc  碳酸根浓度 [mol/L] 典型 0.1
 *                         fTitreVol 滴定体积 [mL] 典型 50.0
 * 出参表 (Outputs)      : fCausticityPct 苛化度 [%] ｜ bValid 结果可信 [-]
 * 单位 (Units)          : 浓度 [mol/L] ｜ 体积 [mL] ｜ 苛化度 [%] ｜ 滴定当量 [mol]
 * 手算算例 (Example)    : fOhConc = 0.8 mol/L，fCo3Conc = 0.1 mol/L，fTitreVol = 50.0 mL
 *                         常数：碳酸根当量倍数 2.0，滴定当量系数 0.0200 mol/mL，
 *                         一致性容差 0.20 mol
 *                         ① OH- 当量 = 0.8000
 *                         ② CO3-- 当量 = 2.0 x 0.1 = 0.2000
 *                         ③ 总当量 = 0.8000 + 0.2000 = 1.0000 mol
 *                         ④ 苛化度 = 0.8000 / 1.0000 x 100.0 = 80.0000 %
 *                         ⑤ 滴定当量 = 50.0 x 0.0200 = 1.0000 mol
 *                         ⑥ 一致性偏差 = 1.0000 - 1.0000 = 0.0000 mol <= 0.20 → 域闸通过
 *                         ⑦ bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 总当量过小（< 1.0E-4 mol）/
 *                         滴定与在线分析偏差超容差 / 出口非有限，均置 bValid = FALSE 且
 *                         fCausticityPct 改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个实型入参 ∪ 4 个中间量 ∪ 1 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 总当量先钳到
 *                         >= 1.0E-4 mol 再作分母
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F4 族 34/40
 *============================================================================*)
FUNCTION FC_DL_GreenLiquorCausticityCalc : BOOL
VAR_INPUT
    fOhConc   : LREAL;   // 氢氧根浓度 [mol/L] / Hydroxide concentration [mol per litre]
    fCo3Conc  : LREAL;   // 碳酸根浓度 [mol/L] / Carbonate concentration [mol per litre]
    fTitreVol : LREAL;   // 滴定体积 [mL] / Titration volume [ml]
END_VAR
VAR_OUTPUT
    fCausticityPct : LREAL;   // 苛化度 [%] / Causticity [percent]
    bValid         : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fEqOh   : LREAL := 0.0;   // OH- 当量 [mol] / Hydroxide equivalent [mol]
    _fEqCo3  : LREAL := 0.0;   // CO3-- 当量 [mol] / Carbonate equivalent [mol]
    _fTotal  : LREAL := 0.0;   // 总当量 [mol] / Total equivalent [mol]
    _fDen    : LREAL := 0.0;   // 分母副本（已钳定）[mol] / Clamped denominator [mol]
    _fCaus   : LREAL := 0.0;   // 苛化度意图 [%] / Causticity intent [percent]
    _fTitre  : LREAL := 0.0;   // 滴定当量 [mol] / Titration equivalent [mol]
    _fDev    : LREAL := 0.0;   // 一致性偏差 [mol] / Consistency deviation [mol]
    _bFin    : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom    : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bMid    : BOOL := FALSE;  // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut    : BOOL := FALSE;  // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_GLC_CO3_EQ   : LREAL := 2.0;      // 碳酸根当量倍数 [-] / Carbonate equivalent multiplier
    DL_GLC_TITRE_K  : LREAL := 0.0200;   // 滴定当量系数 [mol/mL] / Titration equivalent gain
    DL_GLC_TOL      : LREAL := 0.20;     // 一致性容差 [mol] / Consistency tolerance [mol]
    DL_GLC_EQ_FLOOR : LREAL := 1.0E-4;   // 总当量分母保护下限 [mol] / Equivalent floor [mol]
    DL_GLC_PCT      : LREAL := 100.0;    // 百分数换算基数 [%] / Percent conversion base
    DL_GLC_OH_MAX   : LREAL := 10.0;     // OH- 浓度量程上限 [mol/L] / Hydroxide ceiling
    DL_GLC_CO3_MAX  : LREAL := 10.0;     // CO3-- 浓度量程上限 [mol/L] / Carbonate ceiling
    DL_GLC_VOL_MIN  : LREAL := 0.1;      // 滴定体积下限 [mL] / Titration volume floor
    DL_GLC_VOL_MAX  : LREAL := 500.0;    // 滴定体积上限 [mL] / Titration volume ceiling
    DL_GLC_ZERO     : LREAL := 0.0;      // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：苛化度不得以污染值参与石灰乳配比（R19） ---*)
fCausticityPct := 0.0;   // 苛化度安全值 [%] / Safe causticity
bValid         := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fOhConc <> fOhConc) OR ((fOhConc - fOhConc) <> (fOhConc - fOhConc)) THEN _bFin := FALSE; END_IF
IF (fCo3Conc <> fCo3Conc) OR ((fCo3Conc - fCo3Conc) <> (fCo3Conc - fCo3Conc)) THEN _bFin := FALSE; END_IF
IF (fTitreVol <> fTitreVol) OR ((fTitreVol - fTitreVol) <> (fTitreVol - fTitreVol)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜意图计算一：两侧当量与总当量（分母已钳定） ---*)
_fEqOh  := fOhConc;
_fEqCo3 := DL_GLC_CO3_EQ * fCo3Conc;
_fTotal := _fEqOh + _fEqCo3;
_fDen   := _fTotal;
IF _fDen < DL_GLC_EQ_FLOOR THEN _fDen := DL_GLC_EQ_FLOOR; END_IF   // R4 除零保护
_fCaus  := _fEqOh * DL_GLC_PCT / _fDen;
_fCaus  := LIMIT(DL_GLC_ZERO, _fCaus, DL_GLC_PCT);

(*--- 段 3｜意图计算二：滴定当量核对（分析仪漂移的另一路证据） ---*)
_fTitre := fTitreVol * DL_GLC_TITRE_K;
_fDev   := _fTitre - _fTotal;

(*--- 段 4｜组态域闸：浓度、滴定体积与一致性偏差必须落域 ---*)
_bDom := TRUE;
IF (fOhConc < DL_GLC_ZERO) OR (fOhConc > DL_GLC_OH_MAX) THEN _bDom := FALSE; END_IF
IF (fCo3Conc < DL_GLC_ZERO) OR (fCo3Conc > DL_GLC_CO3_MAX) THEN _bDom := FALSE; END_IF
IF (fTitreVol < DL_GLC_VOL_MIN) OR (fTitreVol > DL_GLC_VOL_MAX) THEN _bDom := FALSE; END_IF
IF ABS(_fDev) > DL_GLC_TOL THEN _bDom := FALSE; END_IF

(*--- 段 5｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fEqOh <> _fEqOh) OR ((_fEqOh - _fEqOh) <> (_fEqOh - _fEqOh)) THEN _bMid := FALSE; END_IF
IF (_fEqCo3 <> _fEqCo3) OR ((_fEqCo3 - _fEqCo3) <> (_fEqCo3 - _fEqCo3)) THEN _bMid := FALSE; END_IF
IF (_fTotal <> _fTotal) OR ((_fTotal - _fTotal) <> (_fTotal - _fTotal)) THEN _bMid := FALSE; END_IF
IF (_fCaus <> _fCaus) OR ((_fCaus - _fCaus) <> (_fCaus - _fCaus)) THEN _bMid := FALSE; END_IF
IF (_fDev <> _fDev) OR ((_fDev - _fDev) <> (_fDev - _fDev)) THEN _bMid := FALSE; END_IF

(*--- 段 6｜出口量非有限闸：唯一模拟出口双判（R19） ---*)
_bOut := TRUE;
IF (_fCaus <> _fCaus) OR ((_fCaus - _fCaus) <> (_fCaus - _fCaus)) THEN _bOut := FALSE; END_IF

(*--- 段 7｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fCausticityPct := LIMIT(DL_GLC_ZERO, _fCaus, DL_GLC_PCT);   // 苛化度限幅下发
    bValid         := TRUE;                                     // 本拍结果可信
    FC_DL_GreenLiquorCausticityCalc := TRUE;                    // 返回值同步置 TRUE
ELSE
    fCausticityPct := 0.0;   // 故障安全值：苛化度报零，石灰乳按不足侧保守补加 [%]
    bValid         := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_GreenLiquorCausticityCalc := FALSE;                   // 返回值同步置 FALSE
END_IF;
END_FUNCTION
