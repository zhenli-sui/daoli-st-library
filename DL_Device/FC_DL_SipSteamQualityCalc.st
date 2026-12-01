(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SipSteamQualityCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 纯蒸汽干度与不凝性气体判据（EN285 口径）。两出口：
 *                         ① 干度 —— 由实测过热度反算（过热即带水，干度下降）。EN285 要求
 *                            纯蒸汽干度 >= 0.95，带水会显著降低灭菌时的潜热释放；
 *                         ② 不凝性气体含量 —— 由不凝性气体引起的温升折算成百分比，
 *                            EN285 限值为 3.5 %，超标说明蒸汽发生器或管路夹带空气，
 *                            会在灭菌包内部形成气袋造成冷点；
 *                         另出 bPass 合格位，仅当三项判据同时满足才置 TRUE。
 *                         工艺背景：SIP 与灭菌用纯蒸汽按 EN285 每季验证一次，现场在线仪表
 *                         给出的是温度、压力与不凝性气体温升三个量，本件把它们折成
 *                         EN285 的可判定口径，供批放行前置检查。
 * 入参表 (Inputs)       : fSteamTemp  纯蒸汽温度 [degC] 典型 134.0
 *                         fSteamPress 纯蒸汽压力 [bar] 典型 3.0
 *                         fNcgRise    不凝性气体引起温升 [degC] 典型 0.4
 * 出参表 (Outputs)      : fDryness 干度 [-] ｜ fNcgPct 不凝性气体 [%] ｜ bPass 合格 [-] ｜ bValid
 * 单位 (Units)          : 温度 [degC] ｜ 压力 [bar] ｜ 干度 [-] ｜ 不凝性气体 [%]
 * 手算算例 (Example)    : fSteamTemp = 134.0 degC，fSteamPress = 3.0 bar，fNcgRise = 0.4 degC
 *                         常数：饱和温度基点 100.0 degC，饱和温升系数 16.75 degC/bar，
 *                         过热度折干度系数 0.010 每 K，不凝性气体系数 1.5 %/K，
 *                         干度限值 0.95，不凝性气体限值 3.5 %，过热度限值 2.0 K
 *                         ① 饱和温度 = 100.0 + 16.75 x (3.0 - 1.0) = 133.5000 degC
 *                         ② 过热度 = 134.0 - 133.5 = 0.5000 K
 *                         ③ 干度 = 1.0 - 0.010 x 0.5 = 0.9950
 *                         ④ 不凝性气体 = 0.4 x 1.5 = 0.6000 %
 *                         ⑤ 判定：0.9950 >= 0.95 且 0.6000 <= 3.5 且 0.5 <= 2.0 → bPass = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 *                         备注：饱和温度线性式在 1 ~ 4 bar 区间拟合，实际曲线在 2 bar 处
 *                         偏差约 3 K，故本件仅作 EN285 合格性判定，不作焓值计算依据。
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 压力或温升越域 / 出口非有限
 *                         任一成立即 bValid = FALSE，fDryness 与 fNcgPct 改写安全值 0.0，
 *                         bPass 置 FALSE（不合格侧）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个实型入参 ∪ 4 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 全部除数为常量，
 *                         无动态零分母；过热度取单向（负过热度即湿蒸汽，按 0 处理）
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F3 族 30/30
 *============================================================================*)
FUNCTION FC_DL_SipSteamQualityCalc : BOOL
VAR_INPUT
    fSteamTemp  : LREAL;   // 纯蒸汽温度 [degC] / Pure steam temperature [degC]
    fSteamPress : LREAL;   // 纯蒸汽压力 [bar] / Pure steam pressure [bar]
    fNcgRise    : LREAL;   // 不凝性气体引起温升 [degC] / NCG induced temperature rise [degC]
END_VAR
VAR_OUTPUT
    fDryness : LREAL;   // 干度 [-] / Steam dryness fraction [-]
    fNcgPct  : LREAL;   // 不凝性气体含量 [%] / Non condensable gas content [percent]
    bPass    : BOOL;    // EN285 合格 [-] / EN285 conformity flag
    bValid   : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fTsat   : LREAL := 0.0;  // 饱和温度 [degC] / Saturation temperature [degC]
    _fSuper  : LREAL := 0.0;  // 过热度 [K] / Superheat [K]
    _fDry    : LREAL := 0.0;  // 干度意图 [-] / Dryness intent
    _fNcg    : LREAL := 0.0;  // 不凝性气体意图 [%] / NCG intent [percent]
    _bPass   : BOOL := FALSE; // 合格意图 [-] / Conformity intent
    _bFin    : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom    : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bMid    : BOOL := FALSE; // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut    : BOOL := FALSE; // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_SSQ_TSAT_0  : LREAL := 100.0;  // 饱和温度基点 [degC] / Saturation base temperature
    DL_SSQ_TSAT_K  : LREAL := 16.75;  // 饱和温升系数 [degC/bar] / Saturation gain [degC per bar]
    DL_SSQ_P_REF   : LREAL := 1.0;    // 压力基点 [bar] / Pressure reference [bar]
    DL_SSQ_DRY_K   : LREAL := 0.010;  // 过热度折干度系数 [1/K] / Superheat to dryness gain
    DL_SSQ_NCG_K   : LREAL := 1.5;    // 不凝性气体系数 [%/K] / NCG gain [percent per K]
    DL_SSQ_DRY_LIM : LREAL := 0.95;   // 干度限值 [-] / Dryness limit
    DL_SSQ_NCG_LIM : LREAL := 3.5;    // 不凝性气体限值 [%] / NCG limit [percent]
    DL_SSQ_SUP_LIM : LREAL := 2.0;    // 过热度限值 [K] / Superheat limit [K]
    DL_SSQ_P_MIN   : LREAL := 1.0;    // 压力量程下限 [bar] / Pressure range floor
    DL_SSQ_P_MAX   : LREAL := 6.0;    // 压力量程上限 [bar] / Pressure range ceiling
    DL_SSQ_T_MIN   : LREAL := 90.0;   // 温度量程下限 [degC] / Temperature range floor
    DL_SSQ_T_MAX   : LREAL := 180.0;  // 温度量程上限 [degC] / Temperature range ceiling
    DL_SSQ_RISE_MAX: LREAL := 10.0;   // 温升量程上限 [degC] / Temperature rise ceiling
    DL_SSQ_DRY_MAX : LREAL := 1.0;    // 干度物理上限 [-] / Dryness physical ceiling
    DL_SSQ_NCG_MAX : LREAL := 20.0;   // 不凝性气体量程上限 [%] / NCG range ceiling
    DL_SSQ_ONE     : LREAL := 1.0;    // 单位基准 [-] / Unity base
    DL_SSQ_ZERO    : LREAL := 0.0;    // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：合格位默认不合格，干度与 NCG 报零（R19） ---*)
fDryness := 0.0;   // 干度安全值 [-] / Safe dryness
fNcgPct  := 0.0;   // 不凝性气体安全值 [%] / Safe NCG content
bPass    := FALSE; // 合格位安全值：不合格侧 / Fail-safe not conforming
bValid   := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fSteamTemp <> fSteamTemp) OR ((fSteamTemp - fSteamTemp) <> (fSteamTemp - fSteamTemp)) THEN _bFin := FALSE; END_IF
IF (fSteamPress <> fSteamPress) OR ((fSteamPress - fSteamPress) <> (fSteamPress - fSteamPress)) THEN _bFin := FALSE; END_IF
IF (fNcgRise <> fNcgRise) OR ((fNcgRise - fNcgRise) <> (fNcgRise - fNcgRise)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：温度、压力与温升必须落量程 ---*)
_bDom := TRUE;
IF (fSteamTemp < DL_SSQ_T_MIN) OR (fSteamTemp > DL_SSQ_T_MAX) THEN _bDom := FALSE; END_IF
IF (fSteamPress < DL_SSQ_P_MIN) OR (fSteamPress > DL_SSQ_P_MAX) THEN _bDom := FALSE; END_IF
IF (fNcgRise < DL_SSQ_ZERO) OR (fNcgRise > DL_SSQ_RISE_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：饱和温度与过热度（负过热度即湿蒸汽，按 0 处理） ---*)
_fTsat  := DL_SSQ_TSAT_0 + DL_SSQ_TSAT_K * (fSteamPress - DL_SSQ_P_REF);
_fSuper := fSteamTemp - _fTsat;
IF _fSuper < DL_SSQ_ZERO THEN _fSuper := DL_SSQ_ZERO; END_IF

(*--- 段 4｜意图计算二：干度与不凝性气体含量 ---*)
_fDry := DL_SSQ_ONE - DL_SSQ_DRY_K * _fSuper;
_fDry := LIMIT(DL_SSQ_ZERO, _fDry, DL_SSQ_DRY_MAX);
_fNcg := fNcgRise * DL_SSQ_NCG_K;
_fNcg := LIMIT(DL_SSQ_ZERO, _fNcg, DL_SSQ_NCG_MAX);

(*--- 段 5｜意图计算三：EN285 三项判据（全部满足才算合格） ---*)
_bPass := FALSE;
IF (_fDry >= DL_SSQ_DRY_LIM) AND (_fNcg <= DL_SSQ_NCG_LIM) THEN
    IF _fSuper <= DL_SSQ_SUP_LIM THEN
        _bPass := TRUE;
    END_IF
END_IF

(*--- 段 6｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fTsat <> _fTsat) OR ((_fTsat - _fTsat) <> (_fTsat - _fTsat)) THEN _bMid := FALSE; END_IF
IF (_fSuper <> _fSuper) OR ((_fSuper - _fSuper) <> (_fSuper - _fSuper)) THEN _bMid := FALSE; END_IF
IF (_fDry <> _fDry) OR ((_fDry - _fDry) <> (_fDry - _fDry)) THEN _bMid := FALSE; END_IF
IF (_fNcg <> _fNcg) OR ((_fNcg - _fNcg) <> (_fNcg - _fNcg)) THEN _bMid := FALSE; END_IF

(*--- 段 7｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fDry <> _fDry) OR ((_fDry - _fDry) <> (_fDry - _fDry)) THEN _bOut := FALSE; END_IF
IF (_fNcg <> _fNcg) OR ((_fNcg - _fNcg) <> (_fNcg - _fNcg)) THEN _bOut := FALSE; END_IF

(*--- 段 8｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fDryness := LIMIT(DL_SSQ_ZERO, _fDry, DL_SSQ_DRY_MAX);    // 干度限幅下发
    fNcgPct  := LIMIT(DL_SSQ_ZERO, _fNcg, DL_SSQ_NCG_MAX);    // 不凝性气体限幅下发
    bPass    := _bPass;                                       // 合格位按内部意图下发
    bValid   := TRUE;                                         // 本拍结果可信
    FC_DL_SipSteamQualityCalc := TRUE;                        // 返回值同步置 TRUE
ELSE
    fDryness := 0.0;    // 故障安全值：干度报零 [.] / Fail-safe zero
    fNcgPct  := 0.0;    // 故障安全值：不凝性气体报零 [%] / Fail-safe zero
    bPass    := FALSE;  // 故障安全值：判不合格，走复验流程 / Fail-safe FALSE
    bValid   := FALSE;  // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_SipSteamQualityCalc := FALSE;                       // 返回值同步置 FALSE
END_IF;
END_FUNCTION
