(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VegTanLiquorCalc
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 植鞣液浓度与栲胶补加量配比核算。两出口：
 *                         ① 栲胶补加量 —— 按浴液体积与目标单宁浓度反算栲胶投加量。植鞣靠
 *                            单宁与皮胶原多点氢键交联，浓度低则渗透快但结合少、革身空松；
 *                            浓度高则表面迅速结合形成致密层，阻碍单宁继续渗透，出现「死
 *                            鞣」外紧内松。浓度必须按配方精确配制；
 *                         ② 波美度估算 —— 栲胶液浓度与波美度近似线性，现场没有折光仪时
 *                            用波美计读数反查浓度，故本件同时给出理论波美度供比对。
 * 入参表 (Inputs)       : fTanninPct  目标单宁浓度 [%] 典型 8.0
 *                         fLiquorVol  浴液体积 [m3] 典型 20.0
 *                         fBathTemp   浴液温度 [degC] 典型 20.0
 * 出参表 (Outputs)      : fExtractDose 栲胶补加量 [kg] ｜ fBaumeEst 估算波美度 [degBe] ｜
 *                         bValid 结果可信 [-]
 * 单位 (Units)          : 浓度 [%] ｜ 体积 [m3] ｜ 质量 [kg] ｜ 波美度 [degBe] ｜
 *                         波美系数 [degBe/%] ｜ 温度修正 [degBe/K]
 * 手算算例 (Example)    : fTanninPct = 8.0 %，fLiquorVol = 20.0 m3，fBathTemp = 20.0 degC
 *                         常数：浴液密度 1000.0 kg/m3，波美系数 0.1800 degBe/%，
 *                         温度修正系数 0.045 degBe/K，波美基准温度 20.0 degC
 *                         ① 栲胶量 = 20.0 x 1000.0 x (8.0 / 100.0) = 1600.0000 kg
 *                         ② 浓度项 = 8.0 x 0.1800 = 1.4400 degBe
 *                         ③ 温度修正 = 0.045 x (20.0 - 20.0) = 0.0000 degBe
 *                         ④ 波美度 = 1.4400 - 0.0000 = 1.4400 degBe
 *                         ⑤ bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 浓度、体积、温度越域 /
 *                         出口非有限，均置 bValid = FALSE 且两出口改写安全值 0.0
 *                         （栲胶报零即不补加，避免死鞣，属保守侧）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个实型入参 ∪ 4 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 除数为常量 100.0，
 *                         无动态零分母
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F5 族 42/44
 *============================================================================*)
FUNCTION FC_DL_VegTanLiquorCalc : BOOL
VAR_INPUT
    fTanninPct : LREAL;   // 目标单宁浓度 [%] / Target tannin concentration [percent]
    fLiquorVol : LREAL;   // 浴液体积 [m3] / Bath volume [m3]
    fBathTemp  : LREAL;   // 浴液温度 [degC] / Bath temperature [degC]
END_VAR
VAR_OUTPUT
    fExtractDose : LREAL;   // 栲胶补加量 [kg] / Tannin extract dose [kg]
    fBaumeEst    : LREAL;   // 估算波美度 [degBe] / Estimated Baume degree [degBe]
    bValid       : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fDose   : LREAL := 0.0;   // 栲胶量意图 [kg] / Extract dose intent [kg]
    _fConc   : LREAL := 0.0;   // 浓度波美项 [degBe] / Concentration Baume term [degBe]
    _fTempK  : LREAL := 0.0;   // 温度修正项 [degBe] / Temperature correction term [degBe]
    _fBaume  : LREAL := 0.0;   // 波美度意图 [degBe] / Baume degree intent [degBe]
    _bFin    : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom    : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bMid    : BOOL := FALSE;  // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut    : BOOL := FALSE;  // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_VTL_RHO      : LREAL := 1000.0; // 浴液密度 [kg/m3] / Bath density [kg per m3]
    DL_VTL_PCT      : LREAL := 100.0;  // 百分数换算基数 [%] / Percent conversion base
    DL_VTL_BAUME_K  : LREAL := 0.1800; // 波美系数 [degBe/%] / Baume coefficient
    DL_VTL_TEMP_K   : LREAL := 0.045;  // 温度修正系数 [degBe/K] / Temperature coefficient
    DL_VTL_T_REF    : LREAL := 20.0;   // 波美基准温度 [degC] / Baume reference temperature
    DL_VTL_CONC_MIN : LREAL := 0.5;    // 单宁浓度下限 [%] / Tannin concentration floor
    DL_VTL_CONC_MAX : LREAL := 40.0;   // 单宁浓度上限 [%] / Tannin concentration ceiling
    DL_VTL_VOL_MIN  : LREAL := 0.5;    // 浴液体积下限 [m3] / Bath volume floor
    DL_VTL_VOL_MAX  : LREAL := 200.0;  // 浴液体积上限 [m3] / Bath volume ceiling
    DL_VTL_T_MIN    : LREAL := 10.0;   // 浴液温度下限 [degC] / Bath temperature floor
    DL_VTL_T_MAX    : LREAL := 60.0;   // 浴液温度上限 [degC] / Bath temperature ceiling
    DL_VTL_DOSE_MAX : LREAL := 50000.0;// 栲胶量量程上限 [kg] / Extract dose ceiling [kg]
    DL_VTL_BM_MAX   : LREAL := 20.0;   // 波美度量程上限 [degBe] / Baume degree ceiling
    DL_VTL_ZERO     : LREAL := 0.0;    // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：栲胶投加量不得以污染值下发（R19） ---*)
fExtractDose := 0.0;   // 栲胶量安全值：不补加 [kg] / Fail-safe no extract
fBaumeEst    := 0.0;   // 波美度安全值 [degBe] / Safe Baume degree
bValid       := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fTanninPct <> fTanninPct) OR ((fTanninPct - fTanninPct) <> (fTanninPct - fTanninPct)) THEN _bFin := FALSE; END_IF
IF (fLiquorVol <> fLiquorVol) OR ((fLiquorVol - fLiquorVol) <> (fLiquorVol - fLiquorVol)) THEN _bFin := FALSE; END_IF
IF (fBathTemp <> fBathTemp) OR ((fBathTemp - fBathTemp) <> (fBathTemp - fBathTemp)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：浓度、体积、温度必须落量程 ---*)
_bDom := TRUE;
IF (fTanninPct < DL_VTL_CONC_MIN) OR (fTanninPct > DL_VTL_CONC_MAX) THEN _bDom := FALSE; END_IF
IF (fLiquorVol < DL_VTL_VOL_MIN) OR (fLiquorVol > DL_VTL_VOL_MAX) THEN _bDom := FALSE; END_IF
IF (fBathTemp < DL_VTL_T_MIN) OR (fBathTemp > DL_VTL_T_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：按浓度与体积反算栲胶补加量 ---*)
_fDose := fLiquorVol * DL_VTL_RHO * fTanninPct / DL_VTL_PCT;   // 除数常量 100.0
_fDose := LIMIT(DL_VTL_ZERO, _fDose, DL_VTL_DOSE_MAX);

(*--- 段 4｜意图计算二：波美度估算（浓度项 - 温度修正项） ---*)
_fConc  := fTanninPct * DL_VTL_BAUME_K;
_fTempK := DL_VTL_TEMP_K * (fBathTemp - DL_VTL_T_REF);
_fBaume := _fConc - _fTempK;
_fBaume := LIMIT(DL_VTL_ZERO, _fBaume, DL_VTL_BM_MAX);

(*--- 段 5｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fDose <> _fDose) OR ((_fDose - _fDose) <> (_fDose - _fDose)) THEN _bMid := FALSE; END_IF
IF (_fConc <> _fConc) OR ((_fConc - _fConc) <> (_fConc - _fConc)) THEN _bMid := FALSE; END_IF
IF (_fTempK <> _fTempK) OR ((_fTempK - _fTempK) <> (_fTempK - _fTempK)) THEN _bMid := FALSE; END_IF
IF (_fBaume <> _fBaume) OR ((_fBaume - _fBaume) <> (_fBaume - _fBaume)) THEN _bMid := FALSE; END_IF

(*--- 段 6｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fDose <> _fDose) OR ((_fDose - _fDose) <> (_fDose - _fDose)) THEN _bOut := FALSE; END_IF
IF (_fBaume <> _fBaume) OR ((_fBaume - _fBaume) <> (_fBaume - _fBaume)) THEN _bOut := FALSE; END_IF

(*--- 段 7｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fExtractDose := LIMIT(DL_VTL_ZERO, _fDose, DL_VTL_DOSE_MAX);    // 栲胶量限幅下发
    fBaumeEst    := LIMIT(DL_VTL_ZERO, _fBaume, DL_VTL_BM_MAX);     // 波美度限幅下发
    bValid       := TRUE;                                          // 本拍结果可信
    FC_DL_VegTanLiquorCalc := TRUE;                                // 返回值同步置 TRUE
ELSE
    fExtractDose := 0.0;   // 故障安全值：不补加，防死鞣 [kg] / Fail-safe no extract
    fBaumeEst    := 0.0;   // 故障安全值：波美度报零 [degBe] / Fail-safe zero
    bValid       := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_VegTanLiquorCalc := FALSE;                               // 返回值同步置 FALSE
END_IF;
END_FUNCTION
