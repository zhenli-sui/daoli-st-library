(*==============================================================================
 * 组件名称 (Component)  : FB_DL_LngMrCompositionTrimSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 混合冷剂五组分（N2 / CH4 / C2 / C3 / iC4）多阀配比调节状态机。
 *                         六相闭环：空闲 -> 分析 -> 配比调节 -> 静置观察 -> 完成 / 故障。
 *                         出口 afTrimOut[0..4] 为五个补气阀的阀位百分比（按组分一一对应）。
 *                         工艺背景：MRC 冷剂配比决定压缩机的制冷温位与轴功率，配比偏离
 *                         给定会使压缩机工作点漂移，严重时进入喘振区。补气必须逐组分
 *                         小幅修正并在每次修正后静置观察，因为在线色谱分析滞后 3 ~ 5 min，
 *                         连续追打会造成过调（历史上多次出现「越调越偏」的振荡）。
 *                         故本件采用「算偏差 -> 限幅单步修正 -> 静置 -> 复核」的节拍。
 * 入参表 (Inputs)       : afMolPct 实测五组分摩尔分数 [%] ｜ afMolPctSp 目标配比 [%]
 *                         fSuctionPress 压缩机吸入压力 [bar] ｜ bEnable 使能 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : afTrimOut[0..4] 五阀阀位 [%] ｜ bStable 配比稳定 [-]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9220 ~ 9239，本件专属)：
 *                         9220 信息级 配比稳定达成（eMctDone 相置位）
 *                         9221 故障级 入参非有限（NaN / ±Inf）
 *                         9222 故障级 组态域越界（摩尔分数 / 压力超量程）
 *                         9223 故障级 实测摩尔分数合计偏离 100 % 超 0.5 点
 *                         9224 故障级 目标配比合计偏离 100 % 超 0.5 点
 *                         9225 故障级 分析相超时（300 s）
 *                         9226 故障级 配比调节相超时（1200 s）
 *                         9227 故障级 静置观察相超时（600 s）
 *                         9228 故障级 压缩机吸入压力低于 5 bar（喘振风险）
 *                         9229 故障级 任意组分偏差超过 10 个百分点（不可调）
 *                         9230 故障级 出口量非有限
 *                         9231 故障级 非法相枚举
 *                         复位沿作用域：清锁存与稳定位 + 迁空闲相 + 清五阀给定（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F2 族 11/20
 *============================================================================*)
TYPE E_DL_MctTrimPhase :
(
    eMctIdle    := 0,    // 空闲 / Idle
    eMctAnalyze := 1,    // 组分分析 / Composition analysis
    eMctTrim    := 2,    // 配比调节 / Ratio trimming
    eMctSettle  := 3,    // 静置观察 / Settling observation
    eMctDone    := 4,    // 完成单拍 / Completed pulse phase
    eMctFault   := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_LngMrCompositionTrimSeq
VAR_INPUT
    afMolPct     : ARRAY[0..4] OF LREAL;   // 实测五组分摩尔分数 [%] / Measured mole fractions [percent]
    afMolPctSp   : ARRAY[0..4] OF LREAL;   // 目标五组分摩尔分数 [%] / Target mole fractions [percent]
    fSuctionPress: LREAL;                  // 压缩机吸入压力 [bar] / Compressor suction pressure [bar]
    bEnable      : BOOL;                   // 使能 [-] / Enable
    bReset       : BOOL;                   // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    afTrimOut : ARRAY[0..4] OF LREAL; // 五阀阀位给定 [%] / Valve commands of five components [percent]
    bStable   : BOOL;                 // 配比稳定 [-]/ Composition stable flag
    eState    : E_DL_MctTrimPhase;    // 当前相 [-]/ Current phase
    bFault    : BOOL;                 // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    i         : INT := 0;                                    // 组分循环索引 [-] / Component loop index
    _ePhase   : E_DL_MctTrimPhase := E_DL_MctTrimPhase.eMctIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9220;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bStabL   : BOOL := FALSE;      // 稳定锁存位 [-] / Stability latch
    _afTrim   : ARRAY[0..4] OF LREAL; // 阀位意图 [%] / Valve command intents [percent]
    _afDev    : ARRAY[0..4] OF LREAL; // 组分偏差 [%] / Component deviations [percent]
    _fSumAct  : LREAL := 0.0;       // 实测合计 [%] / Measured total [percent]
    _fSumSp   : LREAL := 0.0;       // 目标合计 [%] / Target total [percent]
    _fDevMax  : LREAL := 0.0;       // 最大组分偏差 [%] / Maximum component deviation [percent]
    _bDoneRpt : BOOL := FALSE;      // 完成单拍内部位 [-] / Internal done pulse
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonAnaly  : TON;                // 分析相驻留计时器 / Analysis dwell timer
    tonTrim   : TON;                // 调节相驻留计时器 / Trim dwell timer
    tonSettle : TON;                // 静置相驻留计时器 / Settling dwell timer
END_VAR
VAR CONSTANT
    DL_MCT_LAST     : INT := 4;       // 组分数组上界 [-] / Last component index
    DL_MCT_X_SUM    : LREAL := 100.0; // 摩尔分数合计基准 [%] / Mole fraction total base
    DL_MCT_X_TOL    : LREAL := 0.5;   // 合计允许偏差 [%] / Allowed total deviation
    DL_MCT_DEV_BAND : LREAL := 0.5;   // 稳定带宽 [%] / Stability band [percent]
    DL_MCT_DEV_MAX  : LREAL := 10.0;  // 单组分最大可调偏差 [%] / Maximum adjustable deviation
    DL_MCT_TRIM_K   : LREAL := 6.0;   // 偏差到阀位增益 [%/1%] / Deviation to valve gain
    DL_MCT_TRIM_MAX : LREAL := 100.0; // 阀位上限 [%] / Valve ceiling
    DL_MCT_P_MIN    : LREAL := 5.0;   // 吸入压力下限 [bar] / Suction pressure floor
    DL_MCT_P_MAX    : LREAL := 60.0;  // 吸入压力量程上限 [bar] / Suction pressure ceiling
    DL_MCT_T_ANALY  : TIME := T#300S;  // 分析相驻留 [s] / Analysis dwell
    DL_MCT_T_TRIM   : TIME := T#1200S; // 调节相超时 [s] / Trim phase timeout
    DL_MCT_T_SETTLE : TIME := T#600S;  // 静置相超时 [s] / Settling phase timeout
    DL_MCT_ZERO     : LREAL := 0.0;    // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bDoneRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonAnaly(IN := (_ePhase = E_DL_MctTrimPhase.eMctAnalyze) AND (NOT _bFault), PT := DL_MCT_T_ANALY);
tonTrim(IN := (_ePhase = E_DL_MctTrimPhase.eMctTrim) AND (NOT _bFault), PT := DL_MCT_T_TRIM);
tonSettle(IN := (_ePhase = E_DL_MctTrimPhase.eMctSettle) AND (NOT _bFault), PT := DL_MCT_T_SETTLE);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存与稳定位 + 迁相位 + 清五阀给定） ---*)
IF NOT _bInit THEN
    _bInit  := TRUE;
    _ePhase := E_DL_MctTrimPhase.eMctIdle;
    _uCode  := 9220;
    _bFault := FALSE;
    _bStabL := FALSE;
    FOR i := 0 TO DL_MCT_LAST DO
        _afTrim[i] := DL_MCT_ZERO;
        _afDev[i]  := DL_MCT_ZERO;
    END_FOR
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase := E_DL_MctTrimPhase.eMctIdle;
    _bFault := FALSE;
    _bStabL := FALSE;
    _uCode  := 9220;
    FOR i := 0 TO DL_MCT_LAST DO
        _afTrim[i] := DL_MCT_ZERO;
        _afDev[i]  := DL_MCT_ZERO;
    END_FOR
END_IF

(*--- 段 4｜入参非有限闸：两个数组逐元素 + 标量（R19 / R79） ---*)
_bFin := TRUE;
IF (fSuctionPress <> fSuctionPress) OR ((fSuctionPress - fSuctionPress) <> (fSuctionPress - fSuctionPress)) THEN _bFin := FALSE; END_IF
FOR i := 0 TO DL_MCT_LAST DO
    IF (afMolPct[i] <> afMolPct[i]) OR ((afMolPct[i] - afMolPct[i]) <> (afMolPct[i] - afMolPct[i])) THEN
        _bFin := FALSE;
    END_IF
    IF (afMolPctSp[i] <> afMolPctSp[i]) OR ((afMolPctSp[i] - afMolPctSp[i]) <> (afMolPctSp[i] - afMolPctSp[i])) THEN
        _bFin := FALSE;
    END_IF
END_FOR

(*--- 段 5｜意图计算一：合计、逐组分偏差与阀位（全部算完再裁决，R22） ---*)
_fSumAct := DL_MCT_ZERO;
_fSumSp  := DL_MCT_ZERO;
_fDevMax := DL_MCT_ZERO;
FOR i := 0 TO DL_MCT_LAST DO
    _fSumAct := _fSumAct + afMolPct[i];
    _fSumSp  := _fSumSp + afMolPctSp[i];
    _afDev[i] := afMolPctSp[i] - afMolPct[i];
    IF ABS(_afDev[i]) > _fDevMax THEN _fDevMax := ABS(_afDev[i]); END_IF
END_FOR
FOR i := 0 TO DL_MCT_LAST DO
    _afTrim[i] := _afDev[i] * DL_MCT_TRIM_K;
    IF _afTrim[i] < DL_MCT_ZERO THEN _afTrim[i] := DL_MCT_ZERO; END_IF
    IF _afTrim[i] > DL_MCT_TRIM_MAX THEN _afTrim[i] := DL_MCT_TRIM_MAX; END_IF
END_FOR

(*--- 段 6｜组态域闸：摩尔分数非负、压力落量程 ---*)
_bDom := TRUE;
IF (fSuctionPress < DL_MCT_P_MIN) OR (fSuctionPress > DL_MCT_P_MAX) THEN _bDom := FALSE; END_IF
FOR i := 0 TO DL_MCT_LAST DO
    IF (afMolPct[i] < DL_MCT_ZERO) OR (afMolPctSp[i] < DL_MCT_ZERO) THEN _bDom := FALSE; END_IF
END_FOR

(*--- 段 7｜成因复核：五成因各自独立码位（R190） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9221;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9222;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF
IF (ABS(_fSumAct - DL_MCT_X_SUM) > DL_MCT_X_TOL) AND (NOT _bFault) THEN
    _uCode  := 9223;                                        // 故障级：实测合计不闭合
    _bFault := TRUE;
END_IF
IF (ABS(_fSumSp - DL_MCT_X_SUM) > DL_MCT_X_TOL) AND (NOT _bFault) THEN
    _uCode  := 9224;                                        // 故障级：目标合计不闭合
    _bFault := TRUE;
END_IF
IF (fSuctionPress < DL_MCT_P_MIN) AND (NOT _bFault) THEN
    _uCode  := 9228;                                        // 故障级：吸入压力过低
    _bFault := TRUE;
END_IF
IF (_fDevMax > DL_MCT_DEV_MAX) AND (NOT _bFault) THEN
    _uCode  := 9229;                                        // 故障级：偏差不可调
    _bFault := TRUE;
END_IF

(*--- 段 8｜状态机主体（CASE 内只写内部量，出口由段 10 统一映射） ---*)
CASE _ePhase OF
    E_DL_MctTrimPhase.eMctIdle :
        IF bEnable AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_MctTrimPhase.eMctAnalyze;
        END_IF
    E_DL_MctTrimPhase.eMctAnalyze :
        (* 分析相：只读不调，等色谱刷新，避免用滞后数据追打 *)
        IF tonAnaly.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_MctTrimPhase.eMctTrim;
        END_IF
        IF tonAnaly.Q AND (NOT _bFault) AND (ABS(_fSumAct - DL_MCT_X_SUM) > DL_MCT_X_TOL) THEN
            _uCode  := 9225;                                // 故障级：分析相无效
            _bFault := TRUE;
        END_IF
    E_DL_MctTrimPhase.eMctTrim :
        (* 调节相：五阀按各自偏差比例给出（单步限幅），偏差全进带才转静置 *)
        IF _fDevMax <= DL_MCT_DEV_BAND THEN
            _ePhase := E_DL_MctTrimPhase.eMctSettle;
        END_IF
        IF tonTrim.Q AND (NOT _bFault) THEN
            _uCode  := 9226;                                // 故障级：调节相超时
            _bFault := TRUE;
        END_IF
    E_DL_MctTrimPhase.eMctSettle :
        (* 静置观察相：阀位保持，等分析滞后过去再复核 *)
        IF tonSettle.Q AND (NOT _bFault) AND (_fDevMax <= DL_MCT_DEV_BAND) THEN
            _bStabL := TRUE;                                // 稳定锁存置位
            _ePhase := E_DL_MctTrimPhase.eMctDone;
        END_IF
        IF tonSettle.Q AND (NOT _bFault) AND (_fDevMax > DL_MCT_DEV_BAND) THEN
            _uCode  := 9227;                                // 故障级：静置相超时
            _bFault := TRUE;
        END_IF
    E_DL_MctTrimPhase.eMctDone :
        _bStabL   := TRUE;
        _bDoneRpt := TRUE;                                  // 内部单拍置位
        _uCode    := 9220;                                  // 信息级：配比稳定
        _ePhase   := E_DL_MctTrimPhase.eMctIdle;
    E_DL_MctTrimPhase.eMctFault :
        FOR i := 0 TO DL_MCT_LAST DO
            _afTrim[i] := DL_MCT_ZERO;                      // 故障相五阀全关
        END_FOR
ELSE
    _uCode  := 9231;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_MctTrimPhase.eMctFault;
END_CASE

(*--- 段 9｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_MctTrimPhase.eMctFault) THEN
    _ePhase := E_DL_MctTrimPhase.eMctFault;
END_IF

(*--- 段 10｜出口统一裁决：故障分支全部出口改写安全值（R19/R23，数组逐元素） ---*)
_bOut := TRUE;
FOR i := 0 TO DL_MCT_LAST DO
    IF (_afTrim[i] <> _afTrim[i]) OR ((_afTrim[i] - _afTrim[i]) <> (_afTrim[i] - _afTrim[i])) THEN
        _bOut := FALSE;
    END_IF
END_FOR
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9230;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    afTrimOut[0] := 0.0;                            // 故障安全值：N2 阀关 [%]
    afTrimOut[1] := 0.0;                            // 故障安全值：CH4 阀关 [%]
    afTrimOut[2] := 0.0;                            // 故障安全值：C2 阀关 [%]
    afTrimOut[3] := 0.0;                            // 故障安全值：C3 阀关 [%]
    afTrimOut[4] := 0.0;                            // 故障安全值：iC4 阀关 [%]
    bStable      := FALSE;                          // 故障安全值：稳定位撤销
    eState       := E_DL_MctTrimPhase.eMctFault;
    bFault       := TRUE;
ELSE
    afTrimOut[0] := LIMIT(DL_MCT_ZERO, _afTrim[0], DL_MCT_TRIM_MAX);
    afTrimOut[1] := LIMIT(DL_MCT_ZERO, _afTrim[1], DL_MCT_TRIM_MAX);
    afTrimOut[2] := LIMIT(DL_MCT_ZERO, _afTrim[2], DL_MCT_TRIM_MAX);
    afTrimOut[3] := LIMIT(DL_MCT_ZERO, _afTrim[3], DL_MCT_TRIM_MAX);
    afTrimOut[4] := LIMIT(DL_MCT_ZERO, _afTrim[4], DL_MCT_TRIM_MAX);
    bStable      := _bStabL OR _bDoneRpt;
    eState       := _ePhase;
    bFault       := FALSE;
END_IF;
END_FUNCTION_BLOCK
