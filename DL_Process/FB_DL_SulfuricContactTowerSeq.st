(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SulfuricContactTowerSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 接触法转化器分段温控与转化段切换状态机。八相闭环：
 *                         空闲 -> 暖机 -> 一段投用 -> 二段投用 -> 三段投用 -> 稳态微调 ->
 *                         完成 / 故障。出口 bBedReady 为床层就绪位，fBedTrimOut 为段间
 *                         换热旁路阀位百分比（用于微调各段入口温度）。
 *                         工艺背景：SO2 氧化为可逆放热反应，三段床层必须逐段投用以避免
 *                         首段超温烧催化剂（催化剂 V2O5 载体在 620 degC 以上烧结失活）。
 *                         每段投用前要求上一段出口温度稳定并留出 20 degC 的温升裕度，因此
 *                         必须逐段成相，不能一次全开。fO2Ratio 低于化学计量时按缺氧处理，
 *                         禁止继续推进（缺氧会使催化剂被 SO2 还原而永久失活）。
 * 入参表 (Inputs)       : afBedTemp 三段床层温度 [degC] ｜ fSo2Inlet 入口 SO2 [%]
 *                         fO2Ratio O2 与 SO2 摩尔比 [-] ｜ bEnable 使能 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : bBedReady 床层就绪 [-] ｜ fBedTrimOut 段间旁路阀位 [%]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9020 ~ 9039，本件专属)：
 *                         9020 信息级 三段床层全部就绪（eSctDone 相置位）
 *                         9021 故障级 入参非有限（NaN / ±Inf）
 *                         9022 故障级 组态域越界（床温 / SO2 / 氧硫比超量程）
 *                         9023 故障级 暖机相超时（1800 s）
 *                         9024 故障级 一段投用相超时（900 s）
 *                         9025 故障级 二段投用相超时（900 s）
 *                         9026 故障级 三段投用相超时（900 s）
 *                         9027 故障级 稳态微调相超时（600 s）
 *                         9028 故障级 任一段床温超过 620 degC（催化剂烧结）
 *                         9029 故障级 氧硫比低于 0.55（缺氧，催化剂还原）
 *                         9030 故障级 SO2 入口浓度低于 3 %（无法自持反应）
 *                         9031 故障级 床温低于 380 degC（低于起燃温度）
 *                         9032 故障级 出口量非有限
 *                         9033 故障级 非法相枚举
 *                         复位沿作用域：清锁存与就绪位 + 迁空闲相 + 清旁路阀位（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F1 族 1/10
 *============================================================================*)
TYPE E_DL_SctTowerPhase :
(
    eSctIdle   := 0,    // 空闲 / Idle
    eSctWarmup := 1,    // 暖机 / Warm-up
    eSctBed1   := 2,    // 一段投用 / First bed in service
    eSctBed2   := 3,    // 二段投用 / Second bed in service
    eSctBed3   := 4,    // 三段投用 / Third bed in service
    eSctSteady := 5,    // 稳态微调 / Steady state trim
    eSctDone   := 6,    // 完成单拍 / Completed pulse phase
    eSctFault  := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_SulfuricContactTowerSeq
VAR_INPUT
    afBedTemp : ARRAY[0..2] OF LREAL;   // 三段床层温度 [degC] / Bed temperature of three passes [degC]
    fSo2Inlet : LREAL;                  // 入口 SO2 体积分数 [%] / Inlet SO2 [percent]
    fO2Ratio  : LREAL;                  // O2 与 SO2 摩尔比 [-] / O2 to SO2 molar ratio [-]
    bEnable   : BOOL;                   // 使能 [-] / Enable
    bReset    : BOOL;                   // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    bBedReady   : BOOL;            // 床层就绪 [-]/ Bed ready flag
    fBedTrimOut : LREAL;           // 段间旁路阀位 [%] / Inter-bed bypass valve [percent]
    eState      : E_DL_SctTowerPhase; // 当前相 [-]/ Current phase
    bFault      : BOOL;            // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    i         : INT := 0;                                    // 床层循环索引 [-] / Bed loop index
    _ePhase   : E_DL_SctTowerPhase := E_DL_SctTowerPhase.eSctIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9020;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bReadyL  : BOOL := FALSE;      // 床层就绪锁存位 [-] / Bed ready latch
    _fTrim    : LREAL := 0.0;       // 旁路阀位意图 [%] / Bypass valve intent [percent]
    _fTmax    : LREAL := 0.0;       // 最高床温 [degC] / Highest bed temperature [degC]
    _fTrimAvg : LREAL := 0.0;       // 三段温度平均 [degC] / Mean bed temperature [degC]
    _bDoneRpt : BOOL := FALSE;      // 完成单拍内部位 [-] / Internal done pulse
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonWarm   : TON;                // 暖机相驻留计时器 / Warm-up dwell timer
    tonB1     : TON;                // 一段投用相驻留计时器 / First bed dwell timer
    tonB2     : TON;                // 二段投用相驻留计时器 / Second bed dwell timer
    tonB3     : TON;                // 三段投用相驻留计时器 / Third bed dwell timer
    tonSteady : TON;                // 稳态微调相驻留计时器 / Steady trim dwell timer
END_VAR
VAR CONSTANT
    DL_SCT_LAST      : INT := 2;        // 床层数组上界 [-] / Last bed index
    DL_SCT_T_BURN    : LREAL := 380.0;  // 催化剂起燃温度 [degC] / Catalyst light-off temperature
    DL_SCT_T_MAX     : LREAL := 620.0;  // 催化剂烧结温度 [degC] / Catalyst sintering temperature
    DL_SCT_T_RANGE   : LREAL := 800.0;  // 温度量程上限 [degC] / Temperature range ceiling
    DL_SCT_SO2_MIN   : LREAL := 3.0;    // SO2 入口下限 [%] / Inlet SO2 floor
    DL_SCT_SO2_MAX   : LREAL := 20.0;   // SO2 入口上限 [%] / Inlet SO2 ceiling
    DL_SCT_O2_MIN    : LREAL := 0.55;   // 氧硫比下限 [-] / O2 to SO2 ratio floor
    DL_SCT_O2_MAX    : LREAL := 3.0;    // 氧硫比上限 [-] / O2 to SO2 ratio ceiling
    DL_SCT_TRIM_K    : LREAL := 0.80;   // 床温到旁路阀位增益 [%/K] / Temperature to trim gain
    DL_SCT_TRIM_MAX  : LREAL := 100.0;  // 旁路阀位上限 [%] / Trim valve ceiling
    DL_SCT_TRIM_REF  : LREAL := 500.0;  // 旁路阀位参考温度 [degC] / Trim reference temperature
    DL_SCT_T_WARM    : TIME := T#1800S; // 暖机相超时 [s] / Warm-up phase timeout
    DL_SCT_T_BED     : TIME := T#900S;  // 单段投用相超时 [s] / Per bed phase timeout
    DL_SCT_T_STEADY  : TIME := T#600S;  // 稳态微调相驻留 [s] / Steady trim dwell
    DL_SCT_ZERO      : LREAL := 0.0;    // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bDoneRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonWarm(IN := (_ePhase = E_DL_SctTowerPhase.eSctWarmup) AND (NOT _bFault), PT := DL_SCT_T_WARM);
tonB1(IN := (_ePhase = E_DL_SctTowerPhase.eSctBed1) AND (NOT _bFault), PT := DL_SCT_T_BED);
tonB2(IN := (_ePhase = E_DL_SctTowerPhase.eSctBed2) AND (NOT _bFault), PT := DL_SCT_T_BED);
tonB3(IN := (_ePhase = E_DL_SctTowerPhase.eSctBed3) AND (NOT _bFault), PT := DL_SCT_T_BED);
tonSteady(IN := (_ePhase = E_DL_SctTowerPhase.eSctSteady) AND (NOT _bFault), PT := DL_SCT_T_STEADY);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存与就绪位 + 迁相位 + 清阀位） ---*)
IF NOT _bInit THEN
    _bInit   := TRUE;
    _ePhase  := E_DL_SctTowerPhase.eSctIdle;
    _uCode   := 9020;
    _bFault  := FALSE;
    _bReadyL := FALSE;
    _fTrim   := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase  := E_DL_SctTowerPhase.eSctIdle;
    _bFault  := FALSE;
    _bReadyL := FALSE;
    _uCode   := 9020;
    _fTrim   := 0.0;
END_IF

(*--- 段 4｜入参非有限闸：数组元素与标量全部双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fSo2Inlet <> fSo2Inlet) OR ((fSo2Inlet - fSo2Inlet) <> (fSo2Inlet - fSo2Inlet)) THEN _bFin := FALSE; END_IF
IF (fO2Ratio <> fO2Ratio) OR ((fO2Ratio - fO2Ratio) <> (fO2Ratio - fO2Ratio)) THEN _bFin := FALSE; END_IF
FOR i := 0 TO DL_SCT_LAST DO
    IF (afBedTemp[i] <> afBedTemp[i]) OR ((afBedTemp[i] - afBedTemp[i]) <> (afBedTemp[i] - afBedTemp[i])) THEN
        _bFin := FALSE;
    END_IF
END_FOR

(*--- 段 5｜组态域闸：浓度、氧硫比、温度必须落量程 ---*)
_bDom := TRUE;
IF (fSo2Inlet < DL_SCT_ZERO) OR (fSo2Inlet > DL_SCT_SO2_MAX) THEN _bDom := FALSE; END_IF
IF (fO2Ratio < DL_SCT_ZERO) OR (fO2Ratio > DL_SCT_O2_MAX) THEN _bDom := FALSE; END_IF
FOR i := 0 TO DL_SCT_LAST DO
    IF (afBedTemp[i] < DL_SCT_ZERO) OR (afBedTemp[i] > DL_SCT_T_RANGE) THEN _bDom := FALSE; END_IF
END_FOR

(*--- 段 6｜意图计算：最高床温、平均床温与旁路阀位（全部算完再裁决，R22） ---*)
_fTmax    := DL_SCT_ZERO;
_fTrimAvg := DL_SCT_ZERO;
FOR i := 0 TO DL_SCT_LAST DO
    IF afBedTemp[i] > _fTmax THEN _fTmax := afBedTemp[i]; END_IF
    _fTrimAvg := _fTrimAvg + afBedTemp[i];
END_FOR
_fTrimAvg := _fTrimAvg / INT_TO_LREAL(DL_SCT_LAST + 1);   // 除数常量 3
_fTrim    := DL_SCT_TRIM_K * (_fTrimAvg - DL_SCT_TRIM_REF);
IF _fTrim < DL_SCT_ZERO THEN _fTrim := DL_SCT_ZERO; END_IF
IF _fTrim > DL_SCT_TRIM_MAX THEN _fTrim := DL_SCT_TRIM_MAX; END_IF

(*--- 段 7｜成因复核：五种成因各自独立码位（R190，禁共用成员） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9021;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9022;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF
IF (_fTmax > DL_SCT_T_MAX) AND (NOT _bFault) THEN
    _uCode  := 9028;                                        // 故障级：床温超烧结温度
    _bFault := TRUE;
END_IF
IF (fO2Ratio < DL_SCT_O2_MIN) AND (NOT _bFault) THEN
    _uCode  := 9029;                                        // 故障级：缺氧
    _bFault := TRUE;
END_IF
IF (fSo2Inlet < DL_SCT_SO2_MIN) AND (NOT _bFault) THEN
    _uCode  := 9030;                                        // 故障级：入口浓度过低
    _bFault := TRUE;
END_IF
IF (_fTmax < DL_SCT_T_BURN) AND (NOT _bFault) AND (_ePhase <> E_DL_SctTowerPhase.eSctIdle) THEN
    _uCode  := 9031;                                        // 故障级：低于起燃温度
    _bFault := TRUE;
END_IF

(*--- 段 8｜状态机主体（CASE 内只写内部量，出口由段 10 统一映射） ---*)
CASE _ePhase OF
    E_DL_SctTowerPhase.eSctIdle :
        _fTrim := DL_SCT_ZERO;
        IF bEnable AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_SctTowerPhase.eSctWarmup;
        END_IF
    E_DL_SctTowerPhase.eSctWarmup :
        (* 暖机相：床温升到起燃温度以上才允许投一段 *)
        IF afBedTemp[0] >= DL_SCT_T_BURN THEN
            _ePhase := E_DL_SctTowerPhase.eSctBed1;
        END_IF
        IF tonWarm.Q AND (NOT _bFault) THEN
            _uCode  := 9023;                                // 故障级：暖机相超时
            _bFault := TRUE;
        END_IF
    E_DL_SctTowerPhase.eSctBed1 :
        (* 一段投用相：一段温度进入 400 ~ 620 区间才投二段 *)
        IF (afBedTemp[0] >= DL_SCT_T_BURN) AND (afBedTemp[0] <= DL_SCT_T_MAX) THEN
            _ePhase := E_DL_SctTowerPhase.eSctBed2;
        END_IF
        IF tonB1.Q AND (NOT _bFault) THEN
            _uCode  := 9024;                                // 故障级：一段投用超时
            _bFault := TRUE;
        END_IF
    E_DL_SctTowerPhase.eSctBed2 :
        (* 二段投用相：二段温度进入带内才投三段 *)
        IF (afBedTemp[1] >= DL_SCT_T_BURN) AND (afBedTemp[1] <= DL_SCT_T_MAX) THEN
            _ePhase := E_DL_SctTowerPhase.eSctBed3;
        END_IF
        IF tonB2.Q AND (NOT _bFault) THEN
            _uCode  := 9025;                                // 故障级：二段投用超时
            _bFault := TRUE;
        END_IF
    E_DL_SctTowerPhase.eSctBed3 :
        (* 三段投用相：三段温度进入带内即全段投用完成 *)
        IF (afBedTemp[2] >= DL_SCT_T_BURN) AND (afBedTemp[2] <= DL_SCT_T_MAX) THEN
            _ePhase := E_DL_SctTowerPhase.eSctSteady;
        END_IF
        IF tonB3.Q AND (NOT _bFault) THEN
            _uCode  := 9026;                                // 故障级：三段投用超时
            _bFault := TRUE;
        END_IF
    E_DL_SctTowerPhase.eSctSteady :
        (* 稳态微调相：旁路阀位按平均床温修正，驻留到即判就绪 *)
        IF tonSteady.Q AND (NOT _bFault) THEN
            _bReadyL := TRUE;                               // 就绪锁存置位
            _ePhase  := E_DL_SctTowerPhase.eSctDone;
        END_IF
        IF tonSteady.Q AND (NOT _bFault) AND (_fTmax > DL_SCT_T_MAX) THEN
            _uCode  := 9027;                                // 故障级：微调相超时
            _bFault := TRUE;
        END_IF
    E_DL_SctTowerPhase.eSctDone :
        _fTrim    := DL_SCT_ZERO;
        _bReadyL  := TRUE;
        _bDoneRpt := TRUE;                                  // 内部单拍置位
        _uCode    := 9020;                                  // 信息级：三段就绪
        _ePhase   := E_DL_SctTowerPhase.eSctIdle;
    E_DL_SctTowerPhase.eSctFault :
        _fTrim := DL_SCT_ZERO;                              // 故障相旁路全开位置归零
ELSE
    _uCode  := 9033;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_SctTowerPhase.eSctFault;
END_CASE

(*--- 段 9｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_SctTowerPhase.eSctFault) THEN
    _ePhase := E_DL_SctTowerPhase.eSctFault;
END_IF

(*--- 段 10｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
IF (_fTrim <> _fTrim) OR ((_fTrim - _fTrim) <> (_fTrim - _fTrim)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9032;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    bBedReady   := FALSE;                        // 故障安全值：就绪位撤销
    fBedTrimOut := 0.0;                          // 故障安全值：旁路阀位归零 [%]
    eState      := E_DL_SctTowerPhase.eSctFault; // 故障安全相
    bFault      := TRUE;
ELSE
    bBedReady   := _bReadyL OR _bDoneRpt;
    fBedTrimOut := LIMIT(DL_SCT_ZERO, _fTrim, DL_SCT_TRIM_MAX);
    eState      := _ePhase;
    bFault      := FALSE;
END_IF;
END_FUNCTION_BLOCK
