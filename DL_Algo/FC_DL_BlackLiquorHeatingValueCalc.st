(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlackLiquorHeatingValueCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 黑液绝干发热量核算（固形物 + 残碱双贡献）。两出口：
 *                         ① 入炉黑液低位发热量 —— 有机物燃烧贡献加上残碱（以 Na2O 计）的
 *                            发热贡献，再按固形物含量折算到入炉黑液的每公斤发热量；
 *                         ② 蒸汽潜力 —— 发热量乘碱回收炉净效率再除以蒸汽焓，得到每吨入炉
 *                            黑液可产蒸汽吨数，是炉膛负荷给定与产汽考核的基准量。
 *                         工艺背景：黑液固形物入炉浓度每提高 1 个百分点，绝干发热量对应的
 *                         蒸汽潜力上升约 1.5 %，故必须把固形物与发热量分开算，不能直接
 *                         用「绝干发热量」代替入炉发热量。
 * 入参表 (Inputs)       : fSolidsPct   入炉黑液固形物 [%] 典型 75.0
 *                         fOrganicsPct 绝干有机物含量 [%] 典型 70.0
 *                         fAlkaliPct   绝干残碱含量（以 Na2O 计）[%] 典型 20.0
 * 出参表 (Outputs)      : fHhvMjkg 入炉黑液发热量 [MJ/kg] ｜ fSteamPotential 蒸汽潜力 [t/t] ｜ bValid
 * 单位 (Units)          : 含量 [%] ｜ 发热量 [MJ/kg] ｜ 蒸汽焓 [MJ/kg] ｜ 效率 [-] ｜ 潜力 [t/t]
 * 手算算例 (Example)    : fSolidsPct = 75.0 %，fOrganicsPct = 70.0 %，fAlkaliPct = 20.0 %
 *                         常数：有机物发热值 13.5 MJ/kg，残碱发热值 6.0 MJ/kg，
 *                         碱回收炉净效率 0.68，蒸汽焓 2.80 MJ/kg
 *                         ① 有机物贡献 = 70.0 x 13.5 / 100.0 = 9.4500 MJ/kg 绝干
 *                         ② 残碱贡献 = 20.0 x 6.0 / 100.0 = 1.2000 MJ/kg 绝干
 *                         ③ 绝干发热量 = 9.4500 + 1.2000 = 10.6500 MJ/kg 绝干
 *                         ④ 入炉发热量 = 10.6500 x 75.0 / 100.0 = 7.9875 MJ/kg
 *                         ⑤ 蒸汽潜力 = 7.9875 x 0.68 / 2.80 = 5.4315 / 2.80 = 1.9398 t/t
 *                         ⑥ bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 固形物与组分越域（固形物
 *                         <= 0 或 > 100、有机物 + 残碱 > 100）/ 出口非有限，均置
 *                         bValid = FALSE 且两出口改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个实型入参 ∪ 4 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 两个除数（100.0、
 *                         蒸汽焓 2.80）均为常量，无动态零分母
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F4 族 40/40
 *============================================================================*)
FUNCTION FC_DL_BlackLiquorHeatingValueCalc : BOOL
VAR_INPUT
    fSolidsPct   : LREAL;   // 入炉黑液固形物 [%] / Fired black liquor solids [percent]
    fOrganicsPct : LREAL;   // 绝干有机物含量 [%] / Organic content of dry solids [percent]
    fAlkaliPct   : LREAL;   // 绝干残碱含量（以 Na2O 计）[%] / Residual alkali of dry solids [percent]
END_VAR
VAR_OUTPUT
    fHhvMjkg       : LREAL;   // 入炉黑液发热量 [MJ/kg] / Fired liquor heating value [MJ per kg]
    fSteamPotential: LREAL;   // 蒸汽潜力 [t/t] / Steam potential [tonne per tonne]
    bValid         : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fOrgMj  : LREAL := 0.0;   // 有机物贡献 [MJ/kg] / Organic contribution [MJ per kg]
    _fAlkMj  : LREAL := 0.0;   // 残碱贡献 [MJ/kg] / Alkali contribution [MJ per kg]
    _fDryHhv : LREAL := 0.0;   // 绝干发热量 [MJ/kg] / Dry heating value [MJ per kg]
    _fWetHhv : LREAL := 0.0;   // 入炉发热量 [MJ/kg] / Fired heating value [MJ per kg]
    _fSteam  : LREAL := 0.0;   // 蒸汽潜力意图 [t/t] / Steam potential intent [tonne per tonne]
    _bFin    : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom    : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bMid    : BOOL := FALSE;  // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut    : BOOL := FALSE;  // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_BLH_ORG_HHV  : LREAL := 13.5;   // 有机物发热值 [MJ/kg] / Organic heating value
    DL_BLH_ALK_HHV  : LREAL := 6.0;    // 残碱发热值 [MJ/kg] / Alkali heating value
    DL_BLH_ETA      : LREAL := 0.68;   // 碱回收炉净效率 [-] / Recovery boiler net efficiency
    DL_BLH_H_STEAM  : LREAL := 2.80;   // 蒸汽焓 [MJ/kg] / Steam enthalpy [MJ per kg]
    DL_BLH_PCT      : LREAL := 100.0;  // 百分数换算基数 [%] / Percent conversion base
    DL_BLH_SOL_MIN  : LREAL := 40.0;   // 固形物量程下限 [%] / Solids range floor
    DL_BLH_SOL_MAX  : LREAL := 100.0;  // 固形物量程上限 [%] / Solids range ceiling
    DL_BLH_COMP_MAX : LREAL := 100.0;  // 组分合计上限 [%] / Component total ceiling
    DL_BLH_HHV_MAX  : LREAL := 40.0;   // 发热量量程上限 [MJ/kg] / Heating value ceiling
    DL_BLH_STM_MAX  : LREAL := 10.0;   // 蒸汽潜力量程上限 [t/t] / Steam potential ceiling
    DL_BLH_ZERO     : LREAL := 0.0;    // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：发热量不得以污染值参与炉膛负荷给定（R19） ---*)
fHhvMjkg        := 0.0;   // 发热量安全值 [MJ/kg] / Safe heating value
fSteamPotential := 0.0;   // 蒸汽潜力安全值 [t/t] / Safe steam potential
bValid          := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fSolidsPct <> fSolidsPct) OR ((fSolidsPct - fSolidsPct) <> (fSolidsPct - fSolidsPct)) THEN _bFin := FALSE; END_IF
IF (fOrganicsPct <> fOrganicsPct) OR ((fOrganicsPct - fOrganicsPct) <> (fOrganicsPct - fOrganicsPct)) THEN _bFin := FALSE; END_IF
IF (fAlkaliPct <> fAlkaliPct) OR ((fAlkaliPct - fAlkaliPct) <> (fAlkaliPct - fAlkaliPct)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：固形物与组分合计必须物理可成立 ---*)
_bDom := TRUE;
IF (fSolidsPct < DL_BLH_SOL_MIN) OR (fSolidsPct > DL_BLH_SOL_MAX) THEN _bDom := FALSE; END_IF
IF (fOrganicsPct < DL_BLH_ZERO) OR (fOrganicsPct > DL_BLH_COMP_MAX) THEN _bDom := FALSE; END_IF
IF (fAlkaliPct < DL_BLH_ZERO) OR (fAlkaliPct > DL_BLH_COMP_MAX) THEN _bDom := FALSE; END_IF
IF (fOrganicsPct + fAlkaliPct) > DL_BLH_COMP_MAX THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：绝干发热量（有机物 + 残碱双贡献） ---*)
_fOrgMj  := fOrganicsPct * DL_BLH_ORG_HHV / DL_BLH_PCT;   // 除数常量 100.0
_fAlkMj  := fAlkaliPct * DL_BLH_ALK_HHV / DL_BLH_PCT;     // 除数常量 100.0
_fDryHhv := _fOrgMj + _fAlkMj;

(*--- 段 4｜意图计算二：按固形物折算入炉发热量与蒸汽潜力 ---*)
_fWetHhv := _fDryHhv * fSolidsPct / DL_BLH_PCT;
_fWetHhv := LIMIT(DL_BLH_ZERO, _fWetHhv, DL_BLH_HHV_MAX);
_fSteam  := _fWetHhv * DL_BLH_ETA / DL_BLH_H_STEAM;       // 分母常量 2.80
_fSteam  := LIMIT(DL_BLH_ZERO, _fSteam, DL_BLH_STM_MAX);

(*--- 段 5｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fOrgMj <> _fOrgMj) OR ((_fOrgMj - _fOrgMj) <> (_fOrgMj - _fOrgMj)) THEN _bMid := FALSE; END_IF
IF (_fAlkMj <> _fAlkMj) OR ((_fAlkMj - _fAlkMj) <> (_fAlkMj - _fAlkMj)) THEN _bMid := FALSE; END_IF
IF (_fDryHhv <> _fDryHhv) OR ((_fDryHhv - _fDryHhv) <> (_fDryHhv - _fDryHhv)) THEN _bMid := FALSE; END_IF
IF (_fWetHhv <> _fWetHhv) OR ((_fWetHhv - _fWetHhv) <> (_fWetHhv - _fWetHhv)) THEN _bMid := FALSE; END_IF
IF (_fSteam <> _fSteam) OR ((_fSteam - _fSteam) <> (_fSteam - _fSteam)) THEN _bMid := FALSE; END_IF

(*--- 段 6｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fWetHhv <> _fWetHhv) OR ((_fWetHhv - _fWetHhv) <> (_fWetHhv - _fWetHhv)) THEN _bOut := FALSE; END_IF
IF (_fSteam <> _fSteam) OR ((_fSteam - _fSteam) <> (_fSteam - _fSteam)) THEN _bOut := FALSE; END_IF

(*--- 段 7｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fHhvMjkg        := LIMIT(DL_BLH_ZERO, _fWetHhv, DL_BLH_HHV_MAX);   // 发热量限幅下发
    fSteamPotential := LIMIT(DL_BLH_ZERO, _fSteam, DL_BLH_STM_MAX);    // 蒸汽潜力限幅下发
    bValid          := TRUE;                                           // 本拍结果可信
    FC_DL_BlackLiquorHeatingValueCalc := TRUE;                         // 返回值同步置 TRUE
ELSE
    fHhvMjkg        := 0.0;   // 故障安全值：发热量报零 [MJ/kg] / Fail-safe zero
    fSteamPotential := 0.0;   // 故障安全值：蒸汽潜力报零 [t/t] / Fail-safe zero
    bValid          := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_BlackLiquorHeatingValueCalc := FALSE;                        // 返回值同步置 FALSE
END_IF;
END_FUNCTION
