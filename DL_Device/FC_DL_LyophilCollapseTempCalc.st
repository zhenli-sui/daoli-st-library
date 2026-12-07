(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LyophilCollapseTempCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 冻干崩解温度判据核算（电阻法拐点 + 冰晶软化修正）。两出口：
 *                         ① 崩解温度 Tg' —— 冰晶网络开始软化、干燥层失去刚性支撑的温度。
 *                            一次干燥的搁板温度必须低于它 2 K 以上，否则饼块塌陷、复溶
 *                            不合格，是冻干工艺最关键的工艺参数；
 *                         ② 崩解风险位 —— 制品当前温度已越过崩解温度即置 TRUE，供一次
 *                            干燥搁板温度联锁降档使用。
 *                         判据来源：冰晶软化时冰与溶质间的导电通路被破坏，制品电阻会在
 *                         很窄的温度带内骤降。本件取「电阻降至初始值 70 % 的第一点」作为
 *                         拐点温度，再按降温速率做补偿（速率越快，拐点实测值越低）。
 * 入参表 (Inputs)       : afProdTemp  四点制品温度 [degC] 典型 -40/-35/-32/-30
 *                         afResistance 四点制品电阻 [kOhm] 典型 100/95/60/30
 *                         afRampRate  四点降温速率 [K/min] 典型 1.0/1.0/1.0/1.0
 * 出参表 (Outputs)      : fTgCollapse 崩解温度 [degC] ｜ bRisk 崩解风险 [-] ｜ bValid
 * 单位 (Units)          : 温度 [degC] ｜ 电阻 [kOhm] ｜ 降温速率 [K/min] ｜
 *                         速率补偿系数 [K per K/min]
 * 手算算例 (Example)    : afProdTemp = -40.0 / -35.0 / -32.0 / -30.0 degC，
 *                         afResistance = 100.0 / 95.0 / 60.0 / 30.0 kOhm，
 *                         afRampRate = 1.0 / 1.0 / 1.0 / 1.0 K/min
 *                         常数：拐点电阻比 0.70，速率参考 1.0 K/min，速率补偿 1.5 K
 *                         ① 初始电阻 = 100.0 kOhm，拐点阈值 = 100.0 x 0.70 = 70.0000 kOhm
 *                         ② 逐点比对：100.0 > 70.0；95.0 > 70.0；60.0 <= 70.0 → 命中第 3 点
 *                         ③ 拐点温度 = -32.0000 degC
 *                         ④ 平均降温速率 = (1.0 + 1.0 + 1.0 + 1.0) / 4.0 = 1.0000 K/min
 *                         ⑤ 速率补偿 = 1.5 x (1.0000 - 1.0) = 0.0000 K
 *                         ⑥ 崩解温度 = -32.0 - 0.0 = -32.0000 degC
 *                         ⑦ 当前制品温度 -30.0 > -32.0 → bRisk = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 初始电阻 <= 0 / 出口非有限
 *                         任一成立即 bValid = FALSE，fTgCollapse 改写安全值 -60.0（取
 *                         最保守低温，搁板被迫降温）且 bRisk 置 TRUE
 * 红线自检 (Redline)    : R19 非有限闸覆盖 12 个数组元素入参 ∪ 5 个中间量 ∪ 1 个出口量；
 *                         R22 拐点搜索用 FOR + 命中标志，不用 RETURN 早退；R4 初始电阻
 *                         先钳到 >= 1.0 kOhm 再作分母，速率个数为常量 4.0
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F3 族 22/30
 *============================================================================*)
FUNCTION FC_DL_LyophilCollapseTempCalc : BOOL
VAR_INPUT
    afProdTemp   : ARRAY[0..3] OF LREAL;   // 四点制品温度 [degC] / Product temperature at four points
    afResistance : ARRAY[0..3] OF LREAL;   // 四点制品电阻 [kOhm] / Product resistance at four points
    afRampRate   : ARRAY[0..3] OF LREAL;   // 四点降温速率 [K/min] / Cooling rate at four points
END_VAR
VAR_OUTPUT
    fTgCollapse : LREAL;   // 崩解温度 [degC] / Collapse temperature [degC]
    bRisk       : BOOL;    // 崩解风险 [-] / Collapse risk flag
    bValid      : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    i        : INT := 0;      // 取样点循环索引 [-] / Sample point loop index
    _fR0     : LREAL := 0.0;  // 初始电阻 [kOhm] / Initial resistance [kOhm]
    _fRth    : LREAL := 0.0;  // 拐点电阻阈值 [kOhm] / Knee resistance threshold [kOhm]
    _fTgRaw  : LREAL := 0.0;  // 拐点温度 [degC] / Knee temperature [degC]
    _fRampSum: LREAL := 0.0;  // 速率累加 [K/min] / Accumulated cooling rate
    _fRampAvg: LREAL := 0.0;  // 平均降温速率 [K/min] / Mean cooling rate
    _fComp   : LREAL := 0.0;  // 速率补偿量 [K] / Rate compensation [K]
    _fTg     : LREAL := 0.0;  // 崩解温度意图 [degC] / Collapse temperature intent [degC]
    _bFound  : BOOL := FALSE; // 拐点命中标志 [-] / Knee found flag
    _bRisk   : BOOL := FALSE; // 崩解风险意图 [-] / Collapse risk intent
    _bFin    : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom    : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bMid    : BOOL := FALSE; // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut    : BOOL := FALSE; // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_LCT_LAST     : INT := 3;      // 取样点数组上界 [-] / Last sample index
    DL_LCT_CNT      : LREAL := 4.0;  // 取样点个数（常量除数）[-] / Sample count divisor
    DL_LCT_KNEE     : LREAL := 0.70; // 拐点电阻比 [-] / Knee resistance ratio
    DL_LCT_RAMP_REF : LREAL := 1.0;  // 速率参考值 [K/min] / Cooling rate reference
    DL_LCT_RAMP_K   : LREAL := 1.5;  // 速率补偿系数 [K per K/min] / Rate compensation gain
    DL_LCT_R_FLOOR  : LREAL := 1.0;  // 初始电阻分母保护下限 [kOhm] / Initial resistance floor
    DL_LCT_R_MAX    : LREAL := 10000.0; // 电阻量程上限 [kOhm] / Resistance ceiling
    DL_LCT_T_MIN    : LREAL := -80.0;   // 制品温度下限 [degC] / Product temperature floor
    DL_LCT_T_MAX    : LREAL := 40.0;    // 制品温度上限 [degC] / Product temperature ceiling
    DL_LCT_RATE_MIN : LREAL := 0.0;     // 降温速率下限 [K/min] / Cooling rate floor
    DL_LCT_RATE_MAX : LREAL := 20.0;    // 降温速率上限 [K/min] / Cooling rate ceiling
    DL_LCT_TG_SAFE  : LREAL := -60.0;   // 崩解温度保守安全值 [degC] / Conservative safe value
    DL_LCT_TG_MIN   : LREAL := -80.0;   // 崩解温度量程下限 [degC] / Collapse temperature floor
    DL_LCT_TG_MAX   : LREAL := 20.0;    // 崩解温度量程上限 [degC] / Collapse temperature ceiling
    DL_LCT_ZERO     : LREAL := 0.0;     // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：崩解温度不得以污染值下发搁板给定（R19） ---*)
fTgCollapse := DL_LCT_TG_SAFE;   // 崩解温度安全值取最保守低温 [degC] / Conservative safe value
bRisk       := TRUE;             // 风险位取保守侧：不可信即报警 / Conservative risk flag
bValid      := FALSE;            // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：三组数组元素全部逐点双判（R19 / R79） ---*)
_bFin := TRUE;
FOR i := 0 TO DL_LCT_LAST DO
    IF (afProdTemp[i] <> afProdTemp[i]) OR ((afProdTemp[i] - afProdTemp[i]) <> (afProdTemp[i] - afProdTemp[i])) THEN
        _bFin := FALSE;
    END_IF
    IF (afResistance[i] <> afResistance[i]) OR ((afResistance[i] - afResistance[i]) <> (afResistance[i] - afResistance[i])) THEN
        _bFin := FALSE;
    END_IF
    IF (afRampRate[i] <> afRampRate[i]) OR ((afRampRate[i] - afRampRate[i]) <> (afRampRate[i] - afRampRate[i])) THEN
        _bFin := FALSE;
    END_IF
END_FOR

(*--- 段 2｜组态域闸：温度、电阻、速率必须落量程 ---*)
_bDom := TRUE;
FOR i := 0 TO DL_LCT_LAST DO
    IF (afProdTemp[i] < DL_LCT_T_MIN) OR (afProdTemp[i] > DL_LCT_T_MAX) THEN _bDom := FALSE; END_IF
    IF (afResistance[i] < DL_LCT_ZERO) OR (afResistance[i] > DL_LCT_R_MAX) THEN _bDom := FALSE; END_IF
    IF (afRampRate[i] < DL_LCT_RATE_MIN) OR (afRampRate[i] > DL_LCT_RATE_MAX) THEN _bDom := FALSE; END_IF
END_FOR
IF afResistance[0] < DL_LCT_R_FLOOR THEN _bDom := FALSE; END_IF   // 初始电阻不可作分母

(*--- 段 3｜意图计算一：拐点搜索（FOR + 命中标志，无 RETURN 早退，R22） ---*)
_fR0     := afResistance[0];
IF _fR0 < DL_LCT_R_FLOOR THEN _fR0 := DL_LCT_R_FLOOR; END_IF      // R4 除零保护
_fRth    := _fR0 * DL_LCT_KNEE;
_fTgRaw  := afProdTemp[DL_LCT_LAST];   // 无拐点时按末点温度处理
_bFound  := FALSE;
FOR i := 0 TO DL_LCT_LAST DO
    IF (NOT _bFound) AND (afResistance[i] <= _fRth) THEN
        _fTgRaw := afProdTemp[i];
        _bFound := TRUE;
    END_IF
END_FOR

(*--- 段 4｜意图计算二：速率补偿与崩解温度 ---*)
_fRampSum := DL_LCT_ZERO;
FOR i := 0 TO DL_LCT_LAST DO
    _fRampSum := _fRampSum + afRampRate[i];
END_FOR
_fRampAvg := _fRampSum / DL_LCT_CNT;                                  // 除数常量 4.0
_fComp    := DL_LCT_RAMP_K * (_fRampAvg - DL_LCT_RAMP_REF);
_fTg      := _fTgRaw - _fComp;
_fTg      := LIMIT(DL_LCT_TG_MIN, _fTg, DL_LCT_TG_MAX);

(*--- 段 5｜意图计算三：崩解风险判定（当前制品温度高于崩解温度即风险） ---*)
_bRisk := FALSE;
IF afProdTemp[DL_LCT_LAST] > _fTg THEN _bRisk := TRUE; END_IF
IF NOT _bFound THEN _bRisk := TRUE; END_IF   // 未捕捉到拐点按最不利处理

(*--- 段 6｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fR0 <> _fR0) OR ((_fR0 - _fR0) <> (_fR0 - _fR0)) THEN _bMid := FALSE; END_IF
IF (_fRth <> _fRth) OR ((_fRth - _fRth) <> (_fRth - _fRth)) THEN _bMid := FALSE; END_IF
IF (_fTgRaw <> _fTgRaw) OR ((_fTgRaw - _fTgRaw) <> (_fTgRaw - _fTgRaw)) THEN _bMid := FALSE; END_IF
IF (_fRampSum <> _fRampSum) OR ((_fRampSum - _fRampSum) <> (_fRampSum - _fRampSum)) THEN _bMid := FALSE; END_IF
IF (_fComp <> _fComp) OR ((_fComp - _fComp) <> (_fComp - _fComp)) THEN _bMid := FALSE; END_IF
IF (_fTg <> _fTg) OR ((_fTg - _fTg) <> (_fTg - _fTg)) THEN _bMid := FALSE; END_IF

(*--- 段 7｜出口量非有限闸：唯一模拟出口双判（R19） ---*)
_bOut := TRUE;
IF (_fTg <> _fTg) OR ((_fTg - _fTg) <> (_fTg - _fTg)) THEN _bOut := FALSE; END_IF

(*--- 段 8｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fTgCollapse := LIMIT(DL_LCT_TG_MIN, _fTg, DL_LCT_TG_MAX);   // 崩解温度限幅下发
    bRisk       := _bRisk;                                     // 风险位按内部意图下发
    bValid      := TRUE;                                       // 本拍结果可信
    FC_DL_LyophilCollapseTempCalc := TRUE;                     // 返回值同步置 TRUE
ELSE
    fTgCollapse := DL_LCT_TG_SAFE;   // 故障安全值：取最保守低温，搁板被迫降温 [degC]
    bRisk       := TRUE;             // 故障安全值：风险位保守置 TRUE
    bValid      := FALSE;            // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_LyophilCollapseTempCalc := FALSE;                    // 返回值同步置 FALSE
END_IF;
END_FUNCTION
