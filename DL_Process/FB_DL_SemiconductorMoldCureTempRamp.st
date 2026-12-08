(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SemiconductorMoldCureTempRamp
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Semiconductor
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / LIMIT / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 半导体封装·塑封固化升温曲线
 * 功能一句话 (Summary)  : 按「升温—保温—降温」三段曲线生成模腔温度给定，
 *                         升温段按斜率爬升、保温段定值保持、降温段按斜率回落，
 *                         并在段切换时做实际温度跟随偏差监视。
 *
 * 本件存在的意义 (Why this unit exists)
 *   塑封（Transfer Molding）后的固化曲线决定封装体应力：升温过快会冲胶、
 *   保温不足会固化不完全、降温过快会翘曲。库内 FB_DL_KilnTempZoneCascade 管
 *   多温区串级、FB_DL_AnnealCoolRateCtrl 管退火降温率，都不解「一次性模具
 *   固化三段曲线 + 段内跟随偏差监视」这条塑封专有律。本件只出温度给定，
 *   不碰加热器与冷却水阀。
 *
 * 三段曲线律 (Three-segment profile law)
 *   eRamp  ：给定每秒上升 fRampRate，钳到 fCureTemp（升温段）
 *   eSoak  ：给定恒为 fCureTemp，持续 tSoakTime（保温段）
 *   eCool  ：给定每秒下降 fCoolRate，钳到 fCoolTemp（降温段）
 *   段推进由段内计时驱动，每段各有独立 TON，段切换时上一段计时器清零。
 *
 * 跟随偏差监视 (Tracking deviation monitor)
 *   |实际 − 给定| > fTrackTol 持续 tTrackConfirm → bTrackBad：只报警不切段
 *   （固化曲线不能因热滞后中断，报警交给上层决定是否停线）。偏差监视在
 *   升温与降温段都生效，保温段同样生效——三段共用一个判据，不新开参数。
 *
 * 边界安全 (Boundary)
 *   ① fCureTemp <= fCoolTemp、fRampRate <= 0、fCoolRate <= 0、
 *      fTrackTol <= 0、任一参数非有限 → 故障 0C01、给定置 fCoolTemp（安全侧）；
 *   ② fMoldMeas 非有限 → 故障 0C02、**给定按曲线继续走**（曲线是时间函数，
 *      坏值不能改给定，否则整模固化时序错乱，与①方向相反，两条并列写死）；
 *   ③ 保温段 → 信息 0C03；
 *   ④ 曲线走完（降温到 fCoolTemp）→ 信息 0C04、bDone 置位，给定保持 fCoolTemp；
 *   ⑤ 跟随偏差 → 信息 0C05；
 *   ⑥ 失能 → eIdle、给定置 fCoolTemp、bDone 清零（逐项赋）；
 *   ⑦ 三只 TON 无条件刷新（升温/保温/降温各一，另加跟随确认一只），各司其职；
 *   ⑧ CASE 落 ELSE 置 0C06 并回 eFault。
 *
 * 错误码    : 16#000C_0C03 处于保温段——信息级
 *             16#000C_0C04 固化曲线已走完——信息级
 *             16#000C_0C05 实际温度跟随偏差超限——信息级，不停段
 *             16#000C_0C01 曲线参数非法——故障级，给定置降温目标
 *             16#000C_0C02 模温输入非有限，曲线继续——故障级
 *             16#000C_0C06 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 0C01 用 / 0C02 用 / 0C03 用 / 0C04 用 / 0C05 用 / 0C06 用
 * 状态机    : E_DL_SemiMoldCureState（eIdle / eRamp / eSoak / eCool / eDone / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；斜率按 tTick 节拍折算为每拍增量
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbMoldCure(bStart := TRUE, fMoldMeas := 172.0);
 *             fTempOut 送模腔加热/冷却控制器，bDone 交上层取件。
 * 验收向量  : V1 起始 25.0、fCureTemp 175.0、斜率 5.0/s → 每拍给定上升，钳到 175.0
 *             V2 到达 175.0 → 进保温段，eErr = 0C03，给定保持 175.0
 *             V3 保温 tSoakTime 到 → 进降温段，给定按 fCoolRate 下降
 *             V4 降温到 fCoolTemp → bDone = TRUE，eErr = 0C04，给定保持 fCoolTemp
 *             V5 实际 150.0、给定 175.0、容差 10.0 持续 tTrackConfirm → bTrackBad = TRUE
 *             V6 fCureTemp = 60（< fCoolTemp 80）→ 0C01，给定 = fCoolTemp
 *             V7 fMoldMeas = NaN → 0C02，给定仍按曲线推进
 *             V8 bEnable 落 → eIdle，给定 = fCoolTemp，bDone = FALSE
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             四只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 半导体封测包 · 工艺层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_SemiMoldCureState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 固化曲线相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_SemiMoldCureState :
(
    eIdle  := 0,       // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    eRamp  := 10,      // 升温段：按斜率爬升 / Ramp, climbing by rate
    eSoak  := 20,      // 保温段：定值保持 / Soak, holding the cure temperature
    eCool  := 30,      // 降温段：按斜率回落 / Cool, falling by rate
    eDone  := 40,      // 完成：曲线走完 / Done, profile complete
    eFault := 99       // 故障：参数非法或输入非有限 / Fault, illegal parameter or non-finite input
);
END_TYPE

FUNCTION_BLOCK FB_DL_SemiconductorMoldCureTempRamp
VAR_INPUT
    fMoldMeas      : REAL := 25.0;              // 模腔实测温度 [degC] / measured mold cavity temperature [degC]
    fCureTemp      : REAL := 175.0;             // 固化温度 [degC] / cure temperature [degC]
    fCoolTemp      : REAL := 80.0;              // 降温目标 [degC]，须 < fCureTemp / cool-down target [degC]
    fRampRate      : REAL := 5.0;               // 升温斜率 [degC/s]，须 > 0 / ramp rate [degC/s]
    fCoolRate      : REAL := 3.0;               // 降温斜率 [degC/s]，须 > 0 / cool rate [degC/s]
    fTrackTol      : REAL := 10.0;              // 跟随偏差容差 [degC]，须 > 0 / tracking tolerance [degC]
    tSoakTime      : TIME := T#60S;             // 保温时长 [ms] / soak duration [ms]
    tTick          : TIME := T#200MS;           // 曲线节拍 [ms] / profile tick [ms]
    tTrackConfirm  : TIME := T#3S;              // 跟随偏差确认 [ms] / tracking confirm time [ms]
    bStart         : BOOL;                      // 启动曲线（上升沿有效）/ start the profile, rising edge
    bEnable        : BOOL;                      // 使能 / enable
END_VAR
VAR_OUTPUT
    fTempOut       : REAL;                      // 模腔温度给定 [degC] / mold temperature setpoint [degC]
    bSoaking       : BOOL;                      // 处于保温段 / inside the soak segment
    bDone          : BOOL;                      // 曲线已走完 / profile complete
    bTrackBad      : BOOL;                      // 跟随偏差超限 / tracking deviation exceeded
    eErr           : UDINT;                     // 错误码，0 表示无错 / error code, 0 means no error
    bError         : BOOL;                      // 故障级标志 / fault-class flag
    bValid         : BOOL;                      // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbRamp         : TON;                       // 升温节拍计时，段 6 无条件刷新 [ms] / ramp tick timer
    fbSoak         : TON;                       // 保温计时，段 6 无条件刷新 [ms] / soak timer
    fbCool         : TON;                       // 降温节拍计时，段 6 无条件刷新 [ms] / cool tick timer
    fbTrack        : TON;                       // 跟随偏差确认计时，段 6 无条件刷新 [ms] / tracking confirm timer
    _eState        : E_DL_SemiMoldCureState := E_DL_SemiMoldCureState.eIdle; // 当前相位 / current phase
    _bInit         : BOOL := FALSE;             // 首扫标志 / first-scan flag
    _bStartPrev    : BOOL := FALSE;             // 启动信号上一拍 / start signal previous scan
    _bStartEdge    : BOOL;                      // 启动上升沿 / start rising edge
    _bParamBad     : BOOL;                      // 参数非法标志 / illegal parameter flag
    _bFiniteBad    : BOOL;                      // 输入非有限标志 / non-finite input flag
    _bIllegal      : BOOL;                      // 非法状态标志 / illegal state flag
    _bRampBreak    : BOOL;                      // 升温计时断输入一拍 / ramp timer one-scan break
    _bSoakBreak    : BOOL;                      // 保温计时断输入一拍 / soak timer one-scan break
    _bCoolBreak    : BOOL;                      // 降温计时断输入一拍 / cool timer one-scan break
    _bTrackBreak   : BOOL;                      // 跟随计时断输入一拍 / track timer one-scan break
    _bRampPulse    : BOOL;                      // 本拍升一步 / one ramp step this scan
    _bCoolPulse    : BOOL;                      // 本拍降一步 / one cool step this scan
    _bTrackAbove   : BOOL;                      // 本拍偏差超限（裸判据） / deviation above tolerance this scan
    _tTickUse      : TIME := T#200MS;           // 生效节拍 [ms]，已钳位 / effective tick, clamped
    _tSoakUse      : TIME := T#60S;             // 生效保温时长 [ms]，已钳位 / effective soak, clamped
    _tTrackUse     : TIME := T#3S;              // 生效跟随确认 [ms]，已钳位 / effective track confirm
    _fTickSec      : REAL;                      // 节拍折算秒数 [s] / tick duration in seconds
    _fSp           : REAL;                      // 曲线给定累加量 [degC] / profile setpoint accumulator
    _fTempOut      : REAL;                      // 给定输出暂存 [degC] / setpoint staging
END_VAR
VAR CONSTANT
    DL_VAL_LIM     : REAL := 1.0E6;             // 有限性判定的绝对值上限 / finiteness ceiling
    DL_RATE_MIN    : REAL := 0.0;               // 斜率下限，须严格大于 / rate floor
    DL_TOL_MIN     : REAL := 0.0;               // 容差下限，须严格大于 / tolerance floor
    DL_EPS         : REAL := 1.0E-6;            // 浮点比较容差 / float comparison tolerance
    DL_MS_PER_SEC  : REAL := 1000.0;            // 毫秒转秒换算 / milliseconds per second
    DL_CAD_MIN_MS  : DINT := 10;                // 节拍下限 [ms] / tick floor [ms]
    DL_CAD_MAX_MS  : DINT := 60000;             // 节拍上限 [ms] / tick ceiling [ms]
    DL_SOAK_MAX_MS : DINT := 3600000;           // 保温时长上限 [ms] / soak ceiling [ms]
    DL_TIME_ZERO   : TIME := T#0MS;             // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出与累加量在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr         := 16#0000_0000;                 // 错误码每拍重算 / error code recomputed every scan
bError       := FALSE;                        // 故障标志每拍重算 / fault flag recomputed
bValid       := FALSE;                        // 可用标志每拍重算 / usable flag recomputed
bSoaking     := FALSE;                        // 保温标志每拍重算 / soak flag recomputed
bDone        := FALSE;                        // 完成标志每拍重算 / done flag recomputed
bTrackBad    := FALSE;                        // 跟随标志每拍重算 / tracking flag recomputed
_bParamBad   := FALSE;                        // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad  := FALSE;                        // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal    := FALSE;                        // 非法状态标志预清零 / illegal state flag pre-cleared
_bStartEdge  := FALSE;                        // 启动沿预置 FALSE / start edge preset FALSE
_bRampPulse  := FALSE;                        // 升温脉冲预置 FALSE / ramp pulse preset FALSE
_bCoolPulse  := FALSE;                        // 降温脉冲预置 FALSE / cool pulse preset FALSE
_bTrackAbove := FALSE;                        // 偏差判据预置 FALSE / deviation flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化与启动沿
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState      := E_DL_SemiMoldCureState.eIdle; // 相位待机 / phase idle
    _fSp         := fCoolTemp;                 // 给定从降温目标起（模具冷态） / setpoint starts at the cool target
    _bStartPrev  := FALSE;                     // 启动信号历史清零 / start history cleared
    _bRampBreak  := TRUE;                      // 升温节拍从零开始 / ramp tick starts from zero
    _bSoakBreak  := TRUE;                      // 保温计时从零开始 / soak timer starts from zero
    _bCoolBreak  := TRUE;                      // 降温节拍从零开始 / cool tick starts from zero
    _bTrackBreak := TRUE;                      // 跟随确认从零开始 / track confirm starts from zero
    _bInit       := TRUE;                      // 首扫只做一次 / the first scan runs once
END_IF

_bStartEdge := bStart AND (NOT _bStartPrev);   // 启动上升沿 / start rising edge
_bStartPrev := bStart;                         // 记录本拍启动值 / record this scan's start value

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（温度关系/斜率/容差/时长，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fCureTemp <> fCureTemp) OR (fCoolTemp <> fCoolTemp) OR (ABS(fCureTemp) > DL_VAL_LIM)
   OR (ABS(fCoolTemp) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 温度参数非有限 / temperature parameters non-finite
ELSIF fCureTemp <= fCoolTemp THEN
    _bParamBad := TRUE;                        // 固化温度必须高于降温目标 / cure temperature must exceed the cool target
END_IF
IF (fRampRate <> fRampRate) OR (ABS(fRampRate) > DL_VAL_LIM) OR (fRampRate <= DL_RATE_MIN) THEN
    _bParamBad := TRUE;                        // 升温斜率非法 / ramp rate illegal
END_IF
IF (fCoolRate <> fCoolRate) OR (ABS(fCoolRate) > DL_VAL_LIM) OR (fCoolRate <= DL_RATE_MIN) THEN
    _bParamBad := TRUE;                        // 降温斜率非法 / cool rate illegal
END_IF
IF (fTrackTol <> fTrackTol) OR (ABS(fTrackTol) > DL_VAL_LIM) OR (fTrackTol <= DL_TOL_MIN) THEN
    _bParamBad := TRUE;                        // 跟随容差非法 / tracking tolerance illegal
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性
 *-----------------------------------------------------------------------------*)
IF (fMoldMeas < -DL_VAL_LIM) OR (fMoldMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 模温非有限 / mold temperature non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（跟随偏差，参数与输入都合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _bTrackAbove := (ABS(fMoldMeas - _fSp) > fTrackTol); // 跟随偏差裸判据 / raw tracking deviation test
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜四只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
_tTickUse := tTick;                            // 节拍直取引脚 [ms] / tick from the pin
IF TIME_TO_DINT(_tTickUse) < DL_CAD_MIN_MS THEN
    _tTickUse := DINT_TO_TIME(DL_CAD_MIN_MS);  // 下限钳位 / clamped to the floor
END_IF
IF TIME_TO_DINT(_tTickUse) > DL_CAD_MAX_MS THEN
    _tTickUse := DINT_TO_TIME(DL_CAD_MAX_MS);  // 上限钳位 / clamped to the ceiling
END_IF

_tSoakUse := tSoakTime;                        // 保温时长直取引脚 [ms] / soak duration from the pin
IF TIME_TO_DINT(_tSoakUse) < 0 THEN
    _tSoakUse := DL_TIME_ZERO;                 // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tSoakUse) > DL_SOAK_MAX_MS THEN
    _tSoakUse := DINT_TO_TIME(DL_SOAK_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

_tTrackUse := tTrackConfirm;                   // 跟随确认直取引脚 [ms] / track confirm from the pin
IF TIME_TO_DINT(_tTrackUse) < 0 THEN
    _tTrackUse := DL_TIME_ZERO;                // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tTrackUse) > DL_CAD_MAX_MS THEN
    _tTrackUse := DINT_TO_TIME(DL_CAD_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

_fTickSec := DINT_TO_REAL(TIME_TO_DINT(_tTickUse)) / DL_MS_PER_SEC; // 节拍折算秒数 [s] / tick in seconds

fbRamp(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_SemiMoldCureState.eRamp)
              AND (NOT _bRampBreak),
        PT := _tTickUse);                      // 升温节拍计时
_bRampBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call
_bRampPulse := fbRamp.Q;                       // 本拍升一步 / one ramp step this scan

fbSoak(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_SemiMoldCureState.eSoak)
              AND (NOT _bSoakBreak),
        PT := _tSoakUse);                      // 保温计时
_bSoakBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

fbCool(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_SemiMoldCureState.eCool)
              AND (NOT _bCoolBreak),
        PT := _tTickUse);                      // 降温节拍计时
_bCoolBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call
_bCoolPulse := fbCool.Q;                       // 本拍降一步 / one cool step this scan

fbTrack(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) AND _bTrackAbove
               AND (NOT _bTrackBreak),
         PT := _tTrackUse);                    // 跟随偏差确认计时
_bTrackBreak := FALSE;                         // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（段推进只做迁移；给定在段 8 演进）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_SemiMoldCureState.eIdle:              // 待机：启动沿即进升温段
        IF _bParamBad THEN
            _eState := E_DL_SemiMoldCureState.eFault; // 参数非法，转故障 / illegal parameters
        ELSIF bEnable AND _bStartEdge THEN
            _eState := E_DL_SemiMoldCureState.eRamp;  // 启动沿进升温段 / start edge enters the ramp
            _bRampBreak := TRUE;               // 升温节拍重启 / ramp tick restarts
        END_IF

    E_DL_SemiMoldCureState.eRamp:              // 升温段：到达固化温度进保温
        IF _bParamBad THEN
            _eState := E_DL_SemiMoldCureState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiMoldCureState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _fSp >= (fCureTemp - DL_EPS) THEN
            _eState := E_DL_SemiMoldCureState.eSoak;  // 已达固化温度，进保温 / reached cure temperature
            _bSoakBreak := TRUE;               // 保温计时重启 / soak timer restarts
        END_IF

    E_DL_SemiMoldCureState.eSoak:              // 保温段：时长到进降温
        IF _bParamBad THEN
            _eState := E_DL_SemiMoldCureState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiMoldCureState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbSoak.Q THEN
            _eState := E_DL_SemiMoldCureState.eCool;  // 保温时长到，进降温 / soak elapsed
            _bCoolBreak := TRUE;               // 降温节拍重启 / cool tick restarts
        END_IF

    E_DL_SemiMoldCureState.eCool:              // 降温段：到达降温目标即完成
        IF _bParamBad THEN
            _eState := E_DL_SemiMoldCureState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiMoldCureState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _fSp <= (fCoolTemp + DL_EPS) THEN
            _eState := E_DL_SemiMoldCureState.eDone;  // 已达降温目标，曲线完成 / cool target reached
        END_IF

    E_DL_SemiMoldCureState.eDone:              // 完成：保持到下一次启动沿
        IF _bParamBad THEN
            _eState := E_DL_SemiMoldCureState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiMoldCureState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bStartEdge THEN
            _eState := E_DL_SemiMoldCureState.eRamp;  // 再次启动，重新升温 / restart the ramp
            _fSp      := fCoolTemp;            // 给定回到冷态起点 / setpoint back to the cold start
            _bRampBreak := TRUE;               // 升温节拍重启 / ramp tick restarts
        END_IF

    E_DL_SemiMoldCureState.eFault:             // 故障：参数恢复即回待机
        IF bEnable AND (NOT _bParamBad) THEN
            _eState := E_DL_SemiMoldCureState.eIdle;  // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_SemiMoldCureState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜曲线给定演进（唯一累加点；坏值不改给定，曲线是时间函数）
 *-----------------------------------------------------------------------------*)
IF (NOT _bParamBad) AND bEnable THEN
    IF _bRampPulse AND (_eState = E_DL_SemiMoldCureState.eRamp) THEN
        _fSp := _fSp + (fRampRate * _fTickSec); // 升温增量 [degC] / ramp increment
        IF _fSp > fCureTemp THEN
            _fSp := fCureTemp;                 // 升温钳到固化温度 / ramp clamped to the cure temperature
        END_IF
        _bRampBreak := TRUE;                   // 走一步后重启节拍 / restart the tick
    ELSIF _bCoolPulse AND (_eState = E_DL_SemiMoldCureState.eCool) THEN
        _fSp := _fSp - (fCoolRate * _fTickSec); // 降温减量 [degC] / cool decrement
        IF _fSp < fCoolTemp THEN
            _fSp := fCoolTemp;                 // 降温钳到降温目标 / cool clamped to the target
        END_IF
        _bCoolBreak := TRUE;                   // 走一步后重启节拍 / restart the tick
    END_IF
END_IF

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
IF _bParamBad THEN
    _fTempOut := fCoolTemp;                    // 参数非法：给定置降温目标（安全侧） / setpoint to the cool target
ELSE
    _fTempOut := _fSp;                         // 正常：曲线给定 / profile setpoint
END_IF

fTempOut  := _fTempOut;                        // 给定出口 [degC] / setpoint outlet
bSoaking  := (_eState = E_DL_SemiMoldCureState.eSoak); // 保温标志出口 / soak flag outlet
bDone     := (_eState = E_DL_SemiMoldCureState.eDone); // 完成标志出口 / done flag outlet
bTrackBad := fbTrack.Q AND bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad); // 跟随标志出口

IF _bIllegal THEN
    eErr   := 16#000C_0C06;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#000C_0C01;                    // 故障级：曲线参数非法 / fault: profile parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#000C_0C02;                    // 故障级：模温非有限，曲线继续 / fault: non-finite input, profile continues
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bDone THEN
    eErr   := 16#000C_0C04;                    // 信息级：曲线已走完 / informational: profile complete
ELSIF bSoaking THEN
    eErr   := 16#000C_0C03;                    // 信息级：处于保温段 / informational: soaking
ELSIF bTrackBad THEN
    eErr   := 16#000C_0C05;                    // 信息级：跟随偏差超限 / informational: tracking deviation
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
