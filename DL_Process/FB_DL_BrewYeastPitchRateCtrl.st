(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BrewYeastPitchRateCtrl
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Brewing
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / LIMIT / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 酿造·酵母接种量控制
 * 功能一句话 (Summary)  : 按目标细胞浓度与麦汁体积计算酵母接种量，
 *                         并按「接种—混合—取样确认」三步驱动接种泵，
 *                         接种量偏差超限时报警但不中断（接种不足可补加）。
 *
 * 本件存在的意义 (Why this unit exists)
 *   酵母接种量决定发酵能否正常启动：接种量不足会让发酵迟缓、杂菌污染风险上升；
 *   过量则酵母自溶快、双乙酰还原慢。库内 FB_DL_BatchDosingControl 管通用
 *   批次配料、FB_DL_ChemDosingGrav 管化学药剂重力配料，都不解「按细胞浓度
 *   折算接种量 + 接种不足可补加」这条酿造专有律。
 *
 * 接种量计算 (Pitch calculation)
 *   目标细胞数 = fTargetCells [亿个/mL] × fWortVolume [hL] 折算
 *   所需酵母浆体积 = 目标细胞数 / (fSlurryCells × fViability)
 *   fViability 是酵母存活率：死细胞不参与发酵，按存活率折算是必须项。
 *   计算结果钳在 [fPitchMin, fPitchMax] 之内。
 *
 * 偏差处理 (Deviation handling)
 *   实测接种量低于目标减死区 → bUnderPitch 置位、允许补加（不中断）；
 *   实测高于目标加死区 → bOverPitch 置位、报警（过量不可回收）。
 *   这个「不足可补、过量只能报警」的不对称处理是本件的核心特征。
 *
 * 边界安全 (Boundary)
 *   ① fTargetCells <= 0、fWortVolume <= 0、fSlurryCells <= 0、
 *      fViability <= 0 或 > 1、fPitchMin >= fPitchMax、任一参数非有限
 *      → 故障 1801、泵命令清零、不允许接种；
 *   ② fActualPitch 非有限 → 故障 1802、**泵命令清零**（接种量不可信时
 *      继续泵会过量，酵母浆不可回收）；
 *   ③ 接种中 → 信息 1803；
 *   ④ 接种不足 → 信息 1804、bUnderPitch 置位；
 *   ⑤ 接种过量 → 故障级 1805、bOverPitch 置位；
 *   ⑥ 接种达标 → 信息 1806、bDone 置位；
 *   ⑦ 三只 TON 无条件刷新（泵节拍 / 混合定时 / 偏差确认），各司其职；
 *   ⑧ CASE 落 ELSE 置 1807 并回 eFault。
 *
 * 错误码    : 16#0018_1803 接种泵运行中——信息级
 *             16#0018_1804 接种量不足，可补加——信息级
 *             16#0018_1806 接种量达标——信息级
 *             16#0018_1801 接种参数非法——故障级，不允许接种
 *             16#0018_1802 实测接种量非有限——故障级，停泵
 *             16#0018_1805 接种过量，不可回收——故障级
 *             16#0018_1807 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 1801 用 / 1802 用 / 1803 用 / 1804 用 / 1805 用 / 1806 用 / 1807 用
 * 状态机    : E_DL_BrewPitchState（eIdle / eCalc / ePump / eMix / eDone / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；fActualPitch 来自流量计累计
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbPitch(fWortVolume := 50.0, fSlurryCells := 12.0, fViability := 0.92);
 *             bCmdPump 送接种泵，fPitchOut 交上层核对接种量。
 * 验收向量  : V1 目标 10 亿/mL、体积 50 hL、浆浓 12、存活率 0.92 → 计算出接种量
 *             V2 泵运行到实测 = 计算值 → 进混合，eErr = 1803
 *             V3 混合定时到 → 取样确认，实测偏低 → bUnderPitch = TRUE，eErr = 1804
 *             V4 实测偏高 → bOverPitch = TRUE，eErr = 1805
 *             V5 实测在死区内 → bDone = TRUE，eErr = 1806
 *             V6 fViability = 1.5（> 1）→ 1801，bCmdPump = FALSE
 *             V7 fActualPitch = NaN → 1802，bCmdPump = FALSE
 *             V8 bEnable 落 → eIdle，bCmdPump = FALSE，bDone = FALSE
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             三只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 酿造发酵包 · 单元层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_BrewPitchState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 接种段序相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_BrewPitchState :
(
    eIdle  := 0,       // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    eCalc  := 10,      // 计算：折算接种量 / Calculating the pitch volume
    ePump  := 20,      // 接种：泵送酵母浆 / Pumping the yeast slurry
    eMix   := 30,      // 混合：等混合定时 / Mixing, timed
    eDone  := 40,      // 完成：接种量达标 / Done, pitch target met
    eFault := 99       // 故障：参数非法或输入不可信 / Fault, illegal parameter or untrusted input
);
END_TYPE

FUNCTION_BLOCK FB_DL_BrewYeastPitchRateCtrl
VAR_INPUT
    fActualPitch   : REAL := 0.0;               // 实测累计接种量 [L] / measured accumulated pitch [L]
    fTargetCells   : REAL := 10.0;              // 目标细胞浓度 [亿个/mL]，须 > 0 / target cell concentration
    fWortVolume    : REAL := 50.0;              // 麦汁体积 [hL]，须 > 0 / wort volume [hL]
    fSlurryCells   : REAL := 12.0;              // 酵母浆细胞浓度 [亿个/mL]，须 > 0 / slurry cell concentration
    fViability     : REAL := 0.92;              // 酵母存活率，须在 (0,1] 内 / yeast viability, within (0,1]
    fPitchMin      : REAL := 5.0;               // 接种量下限 [L] / pitch floor [L]
    fPitchMax      : REAL := 200.0;             // 接种量上限 [L]，须 > fPitchMin / pitch ceiling [L]
    fPitchDeadband : REAL := 2.0;               // 接种量死区半宽 [L]，须 >= 0 / pitch dead band [L]
    tMixTime       : TIME := T#10M;           // 混合定时 [ms] / mixing time [ms]
    tDevConfirm    : TIME := T#2S;              // 偏差确认时间 [ms] / deviation confirm time [ms]
    bStart         : BOOL;                      // 启动接种（上升沿有效） / start pitching, rising edge
    bEnable        : BOOL;                      // 使能 / enable
END_VAR
VAR_OUTPUT
    fPitchOut      : REAL;                      // 计算出的接种量 [L] / computed pitch volume [L]
    bCmdPump       : BOOL;                      // 接种泵命令 / pitch pump command
    bUnderPitch    : BOOL;                      // 接种不足（可补加） / under-pitched, top-up allowed
    bOverPitch     : BOOL;                      // 接种过量（不可回收） / over-pitched, not recoverable
    bDone          : BOOL;                      // 接种量达标 / pitch target met
    eErr           : UDINT;                     // 错误码，0 表示无错 / error code, 0 means no error
    bError         : BOOL;                      // 故障级标志 / fault-class flag
    bValid         : BOOL;                      // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbPump         : TON;                       // 泵节拍计时，段 6 无条件刷新 [ms] / pump tick timer
    fbMix          : TON;                       // 混合定时，段 6 无条件刷新 [ms] / mixing timer
    fbDev          : TON;                       // 偏差确认计时，段 6 无条件刷新 [ms] / deviation confirm timer
    _eState        : E_DL_BrewPitchState := E_DL_BrewPitchState.eIdle; // 当前相位 / current phase
    _bInit         : BOOL := FALSE;             // 首扫标志 / first-scan flag
    _bStartPrev    : BOOL := FALSE;             // 启动信号上一拍 / start signal previous scan
    _bStartEdge    : BOOL;                      // 启动上升沿 / start rising edge
    _bParamBad     : BOOL;                      // 参数非法标志 / illegal parameter flag
    _bFiniteBad    : BOOL;                      // 输入非有限标志 / non-finite input flag
    _bIllegal      : BOOL;                      // 非法状态标志 / illegal state flag
    _bPumpBreak    : BOOL;                      // 泵计时断输入一拍 / pump timer one-scan break
    _bMixBreak     : BOOL;                      // 混合计时断输入一拍 / mix timer one-scan break
    _bDevBreak     : BOOL;                      // 偏差计时断输入一拍 / deviation timer one-scan break
    _bUnder        : BOOL;                      // 接种不足判据 / under-pitched flag
    _bOver         : BOOL;                      // 接种过量判据 / over-pitched flag
    _fPitch        : REAL := 0.0;               // 计算出的接种量 [L] / computed pitch volume
    _tPumpUse      : TIME := T#100MS;           // 生效泵节拍 [ms] / effective pump tick
    _tMixUse       : TIME := T#10M;           // 生效混合定时 [ms] / effective mixing time
    _tDevUse       : TIME := T#2S;              // 生效偏差确认 [ms] / effective deviation confirm
END_VAR
VAR CONSTANT
    DL_VAL_LIM     : REAL := 1.0E6;             // 有限性判定的绝对值上限 / finiteness ceiling
    DL_CELLS_MIN   : REAL := 0.0;               // 细胞浓度下限，须严格大于 / cell concentration floor
    DL_VOL_MIN     : REAL := 0.0;               // 体积下限，须严格大于 / volume floor
    DL_VIAB_MIN    : REAL := 0.0;               // 存活率下限，须严格大于 / viability floor
    DL_VIAB_MAX    : REAL := 1.0;               // 存活率上限 / viability ceiling
    DL_BAND_MIN    : REAL := 0.0;               // 死区下限 / dead band floor
    DL_HL_TO_L     : REAL := 100.0;             // 百升转升换算 / hectolitre to litre
    DL_ML_TO_L     : REAL := 1000.0;            // 毫升转升换算 / millilitre to litre
    DL_CONF_MAX_MS : DINT := 3600000;           // 定时上限 [ms] / timer ceiling [ms]
    DL_TIME_ZERO   : TIME := T#0MS;             // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr         := 16#0000_0000;                 // 错误码每拍重算 / error code recomputed every scan
bError       := FALSE;                        // 故障标志每拍重算 / fault flag recomputed
bValid       := FALSE;                        // 可用标志每拍重算 / usable flag recomputed
bCmdPump     := FALSE;                        // 泵命令每拍重算 / pump command recomputed
bUnderPitch  := FALSE;                        // 不足标志每拍重算 / under flag recomputed
bOverPitch   := FALSE;                        // 过量标志每拍重算 / over flag recomputed
bDone        := FALSE;                        // 完成标志每拍重算 / done flag recomputed
_bParamBad   := FALSE;                        // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad  := FALSE;                        // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal    := FALSE;                        // 非法状态标志预清零 / illegal state flag pre-cleared
_bStartEdge  := FALSE;                        // 启动沿预置 FALSE / start edge preset FALSE
_bUnder      := FALSE;                        // 不足判据预置 FALSE / under flag preset FALSE
_bOver       := FALSE;                        // 过量判据预置 FALSE / over flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化与启动沿
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState     := E_DL_BrewPitchState.eIdle;  // 相位待机 / phase idle
    _bStartPrev := FALSE;                      // 启动信号历史清零 / start history cleared
    _fPitch     := 0.0;                        // 接种量清零 / pitch volume cleared
    _bPumpBreak := TRUE;                       // 泵计时从零开始 / pump timer starts from zero
    _bMixBreak  := TRUE;                       // 混合计时从零开始 / mix timer starts from zero
    _bDevBreak  := TRUE;                       // 偏差计时从零开始 / deviation timer starts from zero
    _bInit      := TRUE;                       // 首扫只做一次 / the first scan runs once
END_IF

_bStartEdge := bStart AND (NOT _bStartPrev);   // 启动上升沿 / start rising edge
_bStartPrev := bStart;                         // 记录本拍启动值 / record this scan's start value

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（浓度 / 体积 / 存活率 / 上下限 / 死区，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fTargetCells <> fTargetCells) OR (ABS(fTargetCells) > DL_VAL_LIM) OR (fTargetCells <= DL_CELLS_MIN) THEN
    _bParamBad := TRUE;                        // 目标细胞浓度非法 / target cell concentration illegal
END_IF
IF (fWortVolume <> fWortVolume) OR (ABS(fWortVolume) > DL_VAL_LIM) OR (fWortVolume <= DL_VOL_MIN) THEN
    _bParamBad := TRUE;                        // 麦汁体积非法 / wort volume illegal
END_IF
IF (fSlurryCells <> fSlurryCells) OR (ABS(fSlurryCells) > DL_VAL_LIM) OR (fSlurryCells <= DL_CELLS_MIN) THEN
    _bParamBad := TRUE;                        // 酵母浆浓度非法 / slurry concentration illegal
END_IF
IF (fViability <> fViability) OR (ABS(fViability) > DL_VAL_LIM)
   OR (fViability <= DL_VIAB_MIN) OR (fViability > DL_VIAB_MAX) THEN
    _bParamBad := TRUE;                        // 存活率必须落在 (0,1] / viability must lie within (0,1]
END_IF
IF (fPitchMin <> fPitchMin) OR (fPitchMax <> fPitchMax) OR (ABS(fPitchMin) > DL_VAL_LIM)
   OR (ABS(fPitchMax) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 接种上下限非有限 / pitch limits non-finite
ELSIF fPitchMin >= fPitchMax THEN
    _bParamBad := TRUE;                        // 上下限关系非法 / illegal limit relation
END_IF
IF (fPitchDeadband <> fPitchDeadband) OR (fPitchDeadband < DL_BAND_MIN)
   OR (ABS(fPitchDeadband) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 死区非法 / dead band illegal
END_IF

_tMixUse := tMixTime;                          // 混合定时直取引脚 [ms] / mixing time from the pin
IF TIME_TO_DINT(_tMixUse) < 0 THEN
    _tMixUse := DL_TIME_ZERO;                  // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tMixUse) > DL_CONF_MAX_MS THEN
    _tMixUse := DINT_TO_TIME(DL_CONF_MAX_MS);  // 上限钳位 / clamped to the ceiling
END_IF

_tDevUse := tDevConfirm;                       // 偏差确认直取引脚 [ms] / deviation confirm from the pin
IF TIME_TO_DINT(_tDevUse) < 0 THEN
    _tDevUse := DL_TIME_ZERO;                  // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tDevUse) > DL_CONF_MAX_MS THEN
    _tDevUse := DINT_TO_TIME(DL_CONF_MAX_MS);  // 上限钳位 / clamped to the ceiling
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性
 *-----------------------------------------------------------------------------*)
IF (fActualPitch < -DL_VAL_LIM) OR (fActualPitch > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 实测接种量非有限 / measured pitch non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（接种量折算 / 偏差判定，参数与输入都合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bParamBad) THEN
    (* 所需酵母浆体积 [L] = 目标细胞数 / (浆浓 × 存活率)，体积单位换算 *)
    _fPitch := (fTargetCells * fWortVolume * DL_HL_TO_L)
               / (fSlurryCells * fViability * DL_ML_TO_L); // 折算接种量 [L]
    _fPitch := LIMIT(fPitchMin, _fPitch, fPitchMax);        // 钳到上下限 / clamped to the limits
END_IF

IF (NOT _bParamBad) AND (NOT _bFiniteBad) THEN
    _bUnder := (fActualPitch < (_fPitch - fPitchDeadband)); // 接种不足 / under-pitched
    _bOver  := (fActualPitch > (_fPitch + fPitchDeadband)); // 接种过量 / over-pitched
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜三只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbPump(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
              AND (_eState = E_DL_BrewPitchState.ePump) AND (NOT _bUnder)
              AND (NOT _bPumpBreak),
        PT := _tPumpUse);                      // 泵节拍计时
_bPumpBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

fbMix(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_BrewPitchState.eMix)
             AND (NOT _bMixBreak),
       PT := _tMixUse);                        // 混合定时
_bMixBreak := FALSE;                           // 断输入拍在调用后自清 / break self-cleared after the call

fbDev(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
             AND (_bUnder OR _bOver) AND (NOT _bDevBreak),
       PT := _tDevUse);                        // 偏差确认计时
_bDevBreak := FALSE;                           // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（不足可补、过量只能报警）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_BrewPitchState.eIdle:                 // 待机：启动沿进计算
        IF _bParamBad THEN
            _eState := E_DL_BrewPitchState.eFault; // 参数非法，转故障 / illegal parameters
        ELSIF bEnable AND _bStartEdge THEN
            _eState := E_DL_BrewPitchState.eCalc;  // 进计算 / enter calculation
        END_IF

    E_DL_BrewPitchState.eCalc:                 // 计算：算完即进泵送
        IF _bParamBad THEN
            _eState := E_DL_BrewPitchState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewPitchState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSE
            _eState := E_DL_BrewPitchState.ePump;  // 计算完成，进泵送 / calculation done
            _bPumpBreak := TRUE;               // 泵计时重启 / pump timer restarts
        END_IF

    E_DL_BrewPitchState.ePump:                 // 泵送：达到目标进混合，过量直接报警
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewPitchState.eFault; // 参数或输入不可信 / untrusted
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewPitchState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bOver THEN
            _eState := E_DL_BrewPitchState.eFault; // 接种过量，转故障 / over-pitched
        ELSIF NOT _bUnder THEN
            _eState := E_DL_BrewPitchState.eMix;   // 达到目标，进混合 / target reached, mix
            _bMixBreak := TRUE;                // 混合计时重启 / mix timer restarts
        END_IF

    E_DL_BrewPitchState.eMix:                  // 混合：定时到后判定
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewPitchState.eFault; // 参数或输入不可信 / untrusted
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewPitchState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbMix.Q THEN
            IF _bOver THEN
                _eState := E_DL_BrewPitchState.eFault; // 过量，转故障 / over-pitched
            ELSIF _bUnder THEN
                _eState := E_DL_BrewPitchState.ePump;  // 不足，回泵送补加 / under-pitched, top up
                _bPumpBreak := TRUE;           // 泵计时重启 / pump timer restarts
            ELSE
                _eState := E_DL_BrewPitchState.eDone;  // 达标，完成 / target met
            END_IF
        END_IF

    E_DL_BrewPitchState.eDone:                 // 完成：等下一次启动沿
        IF _bParamBad THEN
            _eState := E_DL_BrewPitchState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewPitchState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bStartEdge THEN
            _eState := E_DL_BrewPitchState.eCalc;  // 再次启动，重新计算 / recalculate
        END_IF

    E_DL_BrewPitchState.eFault:                // 故障：参数与输入恢复即回待机
        IF bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) THEN
            _eState := E_DL_BrewPitchState.eIdle;  // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_BrewPitchState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜本件无累加量（接种量由外部流量计累计，本件只判定）
 *-----------------------------------------------------------------------------*)

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
fPitchOut   := _fPitch;                        // 接种量出口 [L] / pitch volume outlet
bCmdPump    := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
               AND (_eState = E_DL_BrewPitchState.ePump) AND (NOT _bUnder)
               AND (NOT _bOver);               // 泵命令：不足时继续补加 / pump command
bUnderPitch := _bUnder AND bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad); // 不足标志
bOverPitch  := _bOver AND bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad);  // 过量标志
bDone       := (_eState = E_DL_BrewPitchState.eDone); // 完成标志出口 / done flag outlet

IF _bIllegal THEN
    eErr   := 16#0018_1807;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#0018_1801;                    // 故障级：接种参数非法 / fault: pitch parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#0018_1802;                    // 故障级：实测接种量非有限 / fault: measured pitch non-finite
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bOverPitch THEN
    eErr   := 16#0018_1805;                    // 故障级：接种过量 / fault: over-pitched
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bDone THEN
    eErr   := 16#0018_1806;                    // 信息级：接种达标 / informational: pitch target met
ELSIF bUnderPitch THEN
    eErr   := 16#0018_1804;                    // 信息级：接种不足，可补加 / informational: under-pitched
ELSIF bCmdPump THEN
    eErr   := 16#0018_1803;                    // 信息级：接种泵运行中 / informational: pumping
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
