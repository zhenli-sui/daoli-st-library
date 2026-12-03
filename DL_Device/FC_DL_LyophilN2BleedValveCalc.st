(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LyophilN2BleedValveCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 冻干掺气微压 N2 补气阀位计算（前馈 + 死区比例）。两出口：
 *                         ① 阀位给定 —— 前馈项按当前泄漏率折算维持流量，比例项只在
 *                            偏差超出死区时才叠加。微压控制（箱压 800 ~ 1100 Pa）对
 *                            阀位分辨率极敏感，频繁小幅动作会让压力在给定附近抖动并
 *                            把扰动传到制品，故必须带死区；
 *                         ② 到位标志 —— 压力落在给定 ± 死区带内即置 TRUE，供上位判断
 *                            箱压已稳定、可以进入下一步。
 *                         工艺背景：掺气微压是冻干一次干燥的传热手段，箱压偏高传热差、
 *                         偏低易造成制品飞溅与过滤芯堵塞，故控制带通常只有 ± 3 Pa。
 * 入参表 (Inputs)       : fPressAct 箱压实测 [Pa] 典型 998.0
 *                         fPressSp  箱压给定 [Pa] 典型 1002.0
 *                         fLeakRate 系统泄漏率 [Pa/h] 典型 15.0
 * 出参表 (Outputs)      : fN2ValveOut 补气阀位 [%] ｜ bInBand 压力到位 [-] ｜ bValid
 * 单位 (Units)          : 压力 [Pa] ｜ 泄漏率 [Pa/h] ｜ 阀位 [%] ｜ 比例增益 [%/Pa] ｜
 *                         前馈增益 [%/(Pa/h)]
 * 手算算例 (Example)    : fPressAct = 998.0 Pa，fPressSp = 1002.0 Pa，fLeakRate = 15.0 Pa/h
 *                         常数：死区 2.0 Pa，比例增益 8.0 %/Pa，前馈增益 0.5 %/(Pa/h)，
 *                         前馈上限 60.0 %
 *                         ① 偏差 = 1002.0 - 998.0 = 4.0000 Pa（正＝需补气）
 *                         ② 前馈项 = 15.0 / 0.5 = 30.0000 %
 *                         ③ 偏差 4.0 > 死区 2.0 → 有效偏差 = 4.0000 Pa
 *                         ④ 比例项 = 4.0 x 8.0 = 32.0000 %
 *                         ⑤ 阀位 = 30.0 + 32.0 = 62.0000 %
 *                         ⑥ 到位判定：|4.0| > 2.0 → bInBand = FALSE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1.9E-15）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 压力与泄漏率越域 / 出口非有限
 *                         任一成立即 bValid = FALSE，fN2ValveOut 改写安全值 0.0（关阀，
 *                         宁可憋压也不过量掺气）、bInBand 置 FALSE
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个实型入参 ∪ 5 个中间量 ∪ 1 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 前馈分母为常量 0.5，
 *                         无动态零分母；死区比较取绝对值，双侧对称
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F3 族 26/30
 *============================================================================*)
FUNCTION FC_DL_LyophilN2BleedValveCalc : BOOL
VAR_INPUT
    fPressAct : LREAL;   // 箱压实测 [Pa] / Measured chamber pressure [Pa]
    fPressSp  : LREAL;   // 箱压给定 [Pa] / Chamber pressure setpoint [Pa]
    fLeakRate : LREAL;   // 系统泄漏率 [Pa/h] / System leak rate [Pa per hour]
END_VAR
VAR_OUTPUT
    fN2ValveOut : LREAL;   // 补气阀位给定 [%] / N2 bleed valve command [percent]
    bInBand     : BOOL;    // 压力到位 [-] / Pressure in band flag
    bValid      : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fErr     : LREAL := 0.0;  // 压力偏差 [Pa] / Pressure deviation [Pa]
    _fErrEff  : LREAL := 0.0;  // 死区后有效偏差 [Pa] / Effective deviation after deadband [Pa]
    _fFF      : LREAL := 0.0;  // 前馈项 [%] / Feed forward term [percent]
    _fPTerm   : LREAL := 0.0;  // 比例项 [%] / Proportional term [percent]
    _fOut     : LREAL := 0.0;  // 阀位意图 [%] / Valve command intent [percent]
    _bBand    : BOOL := FALSE; // 到位意图 [-] / In band intent
    _bFin     : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bMid     : BOOL := FALSE; // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut     : BOOL := FALSE; // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_LNB_DEAD    : LREAL := 2.0;      // 控制死区 [Pa] / Control deadband [Pa]
    DL_LNB_KP      : LREAL := 8.0;      // 比例增益 [%/Pa] / Proportional gain [percent per Pa]
    DL_LNB_FF_GAIN : LREAL := 0.5;      // 前馈增益 [%/(Pa/h)] / Feed forward gain
    DL_LNB_FF_MAX  : LREAL := 60.0;     // 前馈项上限 [%] / Feed forward ceiling [percent]
    DL_LNB_OUT_MAX : LREAL := 100.0;    // 阀位上限 [%] / Valve command ceiling
    DL_LNB_P_MIN   : LREAL := 100.0;    // 箱压量程下限 [Pa] / Chamber pressure floor
    DL_LNB_P_MAX   : LREAL := 5000.0;   // 箱压量程上限 [Pa] / Chamber pressure ceiling
    DL_LNB_LEAK_MIN: LREAL := 0.0;      // 泄漏率下限 [Pa/h] / Leak rate floor
    DL_LNB_LEAK_MAX: LREAL := 500.0;    // 泄漏率上限 [Pa/h] / Leak rate ceiling
    DL_LNB_ZERO    : LREAL := 0.0;      // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：阀位不得以污染值下发，默认关阀（R19） ---*)
fN2ValveOut := 0.0;   // 阀位安全值：关阀 [%] / Fail-safe closed valve
bInBand     := FALSE; // 到位安全值：未到位 / Fail-safe not in band
bValid      := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fPressAct <> fPressAct) OR ((fPressAct - fPressAct) <> (fPressAct - fPressAct)) THEN _bFin := FALSE; END_IF
IF (fPressSp <> fPressSp) OR ((fPressSp - fPressSp) <> (fPressSp - fPressSp)) THEN _bFin := FALSE; END_IF
IF (fLeakRate <> fLeakRate) OR ((fLeakRate - fLeakRate) <> (fLeakRate - fLeakRate)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：压力与泄漏率必须落量程（压力计为绝压微压变送器） ---*)
_bDom := TRUE;
IF (fPressAct < DL_LNB_P_MIN) OR (fPressAct > DL_LNB_P_MAX) THEN _bDom := FALSE; END_IF
IF (fPressSp < DL_LNB_P_MIN) OR (fPressSp > DL_LNB_P_MAX) THEN _bDom := FALSE; END_IF
IF (fLeakRate < DL_LNB_LEAK_MIN) OR (fLeakRate > DL_LNB_LEAK_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：前馈项（按泄漏率折算维持流量，带自身上限） ---*)
_fFF := fLeakRate / DL_LNB_FF_GAIN;      // 分母常量 0.5
_fFF := LIMIT(DL_LNB_ZERO, _fFF, DL_LNB_FF_MAX);

(*--- 段 4｜意图计算二：死区 + 比例项 ---*)
_fErr    := fPressSp - fPressAct;        // 正偏差 = 需补气
_fErrEff := DL_LNB_ZERO;
IF ABS(_fErr) > DL_LNB_DEAD THEN
    _fErrEff := _fErr;                   // 只有越出死区才动比例项，抗微压抖动
END_IF
_fPTerm := _fErrEff * DL_LNB_KP;
_fOut   := _fFF + _fPTerm;
_fOut   := LIMIT(DL_LNB_ZERO, _fOut, DL_LNB_OUT_MAX);

(*--- 段 5｜意图计算三：到位判定（带内即不动阀，供上位判稳定） ---*)
_bBand := FALSE;
IF ABS(_fErr) <= DL_LNB_DEAD THEN _bBand := TRUE; END_IF

(*--- 段 6｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fErr <> _fErr) OR ((_fErr - _fErr) <> (_fErr - _fErr)) THEN _bMid := FALSE; END_IF
IF (_fErrEff <> _fErrEff) OR ((_fErrEff - _fErrEff) <> (_fErrEff - _fErrEff)) THEN _bMid := FALSE; END_IF
IF (_fFF <> _fFF) OR ((_fFF - _fFF) <> (_fFF - _fFF)) THEN _bMid := FALSE; END_IF
IF (_fPTerm <> _fPTerm) OR ((_fPTerm - _fPTerm) <> (_fPTerm - _fPTerm)) THEN _bMid := FALSE; END_IF
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> (_fOut - _fOut)) THEN _bMid := FALSE; END_IF

(*--- 段 7｜出口量非有限闸：唯一模拟出口双判（R19） ---*)
_bOut := TRUE;
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> (_fOut - _fOut)) THEN _bOut := FALSE; END_IF

(*--- 段 8｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fN2ValveOut := LIMIT(DL_LNB_ZERO, _fOut, DL_LNB_OUT_MAX);   // 阀位限幅下发
    bInBand     := _bBand;                                     // 到位位按内部意图下发
    bValid      := TRUE;                                       // 本拍结果可信
    FC_DL_LyophilN2BleedValveCalc := TRUE;                     // 返回值同步置 TRUE
ELSE
    fN2ValveOut := 0.0;    // 故障安全值：关阀，宁可憋压也不过量掺气 [%] / Fail-safe closed
    bInBand     := FALSE;  // 故障安全值：到位位置 FALSE / Fail-safe FALSE
    bValid      := FALSE;  // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_LyophilN2BleedValveCalc := FALSE;                    // 返回值同步置 FALSE
END_IF;
END_FUNCTION
