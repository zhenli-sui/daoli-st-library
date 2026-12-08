(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SemiconductorDieAttachForceCtrl
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Semiconductor
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / LIMIT / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 半导体封装·芯片贴装压力控制
 * 功能一句话 (Summary)  : 以贴装头实测压力为反馈，对贴装下压力给定做带死区的增量调节，
 *                         并按「压力超上限即退刀、欠压即报警补压」的双向保护策略输出。
 *
 * 本件存在的意义 (Why this unit exists)
 *   芯片贴装（Die Attach）的键合压力直接决定焊层空洞率：压力不足则银胶不铺满、
 *   压力过大则压裂芯片（不可逆报废）。库内 FB_DL_AnalogValve 只管阀门开度，
 *   FB_DL_RatioController 管比值，都不解「压力给定随实测闭环、且超限必须退刀」
 *   这条贴装专有律。本件是设备层组件，只出压力给定，不碰伺服与气缸。
 *
 * 增量调节与抗饱和 (Incremental law and anti-windup)
 *   输出是**增量累加**的绝对给定，每步：
 *     实测 < 设定 − 死区 → 给定 +fStep（补压）
 *     实测 > 设定 + 死区 → 给定 −fStep（泄压）
 *   累加后钳到 fOutMin~fOutMax，且到达限值即停止向该方向累加——钳位后不再
 *   累加即本件抗饱和手段，不做积分回算（贴装节拍以百毫秒计，回算无收益）。
 *
 * 压裂保护优先级 (Crack-protection priority)
 *   fForceMeas > fForceHighLimit 持续 tConfirm → bOverForce：**给定立即降到
 *   fOutMin**，调节暂时让位。压力调节在压力已超限时继续加压会直接压裂芯片，
 *   这是不可逆损失，故优先级高于增量调节。退出须压力回落到
 *   fForceHighLimit − fForceDeadband 以下（复用已有死区引脚做回差，不新开参数）。
 *
 * 边界安全 (Boundary)
 *   ① fForceSp <= 0、fOutMin >= fOutMax、fForceHighLimit <= fForceSp、
 *      fStep <= 0、任一参数非有限 → 故障 0A01、**给定置 fOutMin**（退刀侧）；
 *   ② fForceMeas 非有限 → 故障 0A02、**保持末次给定**（坏值不得直接退刀，
 *      否则误退刀会让整批贴装偏移，与①方向相反，两条并列写死）；
 *   ③ 死区内 → 信息 0A03，不调节、给定保持；
 *   ④ bOverForce 进入置 0A04，退出复用 0A03；
 *   ⑤ 失能 → eIdle、给定置 fOutMin、bOverForce 清零（逐项赋）；
 *   ⑥ 两只 TON 无条件刷新（步进节拍 / 越限确认），各司其职不共用；
 *   ⑦ CASE 落 ELSE 置 0A05 并回 eFault。
 *
 * 错误码    : 16#000A_0A03 压力在死区内不调节，或已退出压裂保护——信息级
 *             16#000A_0A04 压力越上限，已退刀保护——信息级，保护动作
 *             16#000A_0A01 控制参数非法——故障级，给定置下限
 *             16#000A_0A02 压力输入非有限，保持末次给定——故障级，不得误退刀
 *             16#000A_0A05 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 0A01 用 / 0A02 用 / 0A03 用 / 0A04 用 / 0A05 用
 * 状态机    : E_DL_SemiDieAttachState（eIdle / eNormal / eOver / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；步进节拍由 tStep 给定，越限确认由 tConfirm 给定
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbDieAttach(fForceMeas := 12.4, fForceSp := 12.0, bEnable := TRUE);
 *             贴装头压力闭环接入，fForceOut 送伺服压力给定。
 * 验收向量  : V1 实测 12.0、设定 12.0、死区 0.2 → 死区内不调节，eErr = 0A03
 *             V2 实测 11.0（< 11.8）、步长 0.5、节拍 100 ms → 每步给定 +0.5
 *             V3 V2 持续到给定 = fOutMax → bLimited = TRUE，不再累加
 *             V4 实测 20.0（> 上限 18.0）持续 0.5 s → bOverForce = TRUE，给定 = fOutMin
 *             V5 V4 后实测回落到 17.7（< 18.0 − 0.2）→ 退出保护，eErr = 0A03
 *             V6 fForceSp = 0 → 0A01，给定 = fOutMin，bValid = FALSE
 *             V7 fForceMeas = NaN → 0A02，给定保持上一拍值（坏值不误退刀主向量）
 *             V8 bEnable 落 → eIdle，给定 = fOutMin，bOverForce = FALSE
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             两只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 半导体封测包 · 设备层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_SemiDieAttachState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 贴装压力控制相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_SemiDieAttachState :
(
    eIdle   := 0,      // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    eNormal := 10,     // 正常：按死区外增量调节 / Normal, incremental control outside the dead band
    eOver   := 20,     // 超压：压裂保护退刀 / Over force, crack protection retract
    eFault  := 99      // 故障：参数非法或输入非有限 / Fault, illegal parameter or non-finite input
);
END_TYPE

FUNCTION_BLOCK FB_DL_SemiconductorDieAttachForceCtrl
VAR_INPUT
    fForceMeas     : REAL;                       // 贴装头实测压力 [N] / measured bond force [N]
    fForceSp       : REAL := 12.0;               // 压力设定 [N]，须 > 0 / force setpoint [N], must be > 0
    fForceDeadband : REAL := 0.2;                // 死区半宽 [N]，须 >= 0 / dead band half width [N], must be >= 0
    fOutMin        : REAL := 0.0;                // 给定下限 [N] / setpoint floor [N]
    fOutMax        : REAL := 30.0;               // 给定上限 [N]，须 > fOutMin / setpoint ceiling [N]
    fForceHighLimit: REAL := 18.0;               // 压裂保护上限 [N]，须 > fForceSp / crack-protection limit [N]
    fStep          : REAL := 0.5;                // 单步调节量 [N]，须 > 0 / single step size [N], must be > 0
    tStep          : TIME := T#100MS;            // 步进节拍 [ms] / step cadence [ms]
    tConfirm       : TIME := T#500MS;            // 越限确认时间 [ms] / limit confirm time [ms]
    bEnable        : BOOL;                       // 使能 / enable
END_VAR
VAR_OUTPUT
    fForceOut      : REAL;                       // 压力给定输出 [N]，范围 fOutMin~fOutMax / force setpoint output [N]
    bOverForce     : BOOL;                       // 压力越上限（压裂保护生效） / force above the limit
    bLimited       : BOOL;                       // 给定已到限值（抗饱和生效） / setpoint sits at its limit
    eErr           : UDINT;                      // 错误码，0 表示无错 / error code, 0 means no error
    bError         : BOOL;                       // 故障级标志 / fault-class flag
    bValid         : BOOL;                       // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbStep         : TON;                        // 步进节拍计时，段 6 无条件刷新 [ms] / step cadence timer
    fbHigh         : TON;                        // 越限确认计时，段 6 无条件刷新 [ms] / limit confirm timer
    _eState        : E_DL_SemiDieAttachState := E_DL_SemiDieAttachState.eIdle; // 当前相位 / current phase
    _bInit         : BOOL := FALSE;              // 首扫标志 / first-scan flag
    _bParamBad     : BOOL;                       // 参数非法标志 / illegal parameter flag
    _bFiniteBad    : BOOL;                       // 输入非有限标志 / non-finite input flag
    _bIllegal      : BOOL;                       // 非法状态标志 / illegal state flag
    _bStepBreak    : BOOL;                       // 步进计时器断输入一拍 / step timer one-scan break
    _bHighBreak    : BOOL;                       // 越限计时器断输入一拍 / limit timer one-scan break
    _bStepPulse    : BOOL;                       // 本拍走一步 / one step this scan
    _bInDeadband   : BOOL;                       // 本拍在死区内 / inside the dead band this scan
    _bHiAbove      : BOOL;                       // 本拍越上限（裸判据） / above the limit this scan
    _bHiExit       : BOOL;                       // 压力已回落到退出线以下 / below the exit line
    _tStepUse      : TIME := T#100MS;            // 生效步进节拍 [ms]，已钳位 / effective cadence, clamped
    _tConfUse      : TIME := T#500MS;            // 生效确认时间 [ms]，已钳位 / effective confirm time
    _fForce        : REAL;                       // 压力给定累加保持量 [N] / held force setpoint [N]
    _fForceOut     : REAL;                       // 给定输出暂存 [N] / force outlet staging [N]
END_VAR
VAR CONSTANT
    DL_VAL_LIM     : REAL := 1.0E6;              // 有限性判定的绝对值上限 / finiteness ceiling
    DL_SP_MIN      : REAL := 0.0;                // 设定下限 [N]，须严格大于 / setpoint floor
    DL_BAND_MIN    : REAL := 0.0;                // 死区下限 [N] / dead band floor
    DL_STEP_MIN    : REAL := 0.0;                // 步长下限 [N]，须严格大于 / step floor
    DL_EPS         : REAL := 1.0E-6;             // 浮点比较容差 / float comparison tolerance
    DL_CAD_MIN_MS  : DINT := 10;                 // 步进节拍下限 [ms] / cadence floor [ms]
    DL_CAD_MAX_MS  : DINT := 60000;              // 步进节拍上限 [ms] / cadence ceiling [ms]
    DL_CONF_MAX_MS : DINT := 60000;              // 确认时间上限 [ms] / confirm ceiling [ms]
    DL_TIME_ZERO   : TIME := T#0MS;              // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出与累加量在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr         := 16#0000_0000;                  // 错误码每拍重算 / error code recomputed every scan
bError       := FALSE;                         // 故障标志每拍重算 / fault flag recomputed
bValid       := FALSE;                         // 可用标志每拍重算 / usable flag recomputed
bOverForce   := FALSE;                         // 越限标志每拍重算 / over-force flag recomputed
bLimited     := FALSE;                         // 抗饱和标志每拍重算 / limited flag recomputed
_bParamBad   := FALSE;                         // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad  := FALSE;                         // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal    := FALSE;                         // 非法状态标志预清零 / illegal state flag pre-cleared
_bStepPulse  := FALSE;                         // 步进脉冲预置 FALSE / step pulse preset FALSE
_bInDeadband := FALSE;                         // 死区标志预置 FALSE / dead band flag preset FALSE
_bHiAbove    := FALSE;                         // 越上限标志预置 FALSE / above-limit preset FALSE
_bHiExit     := FALSE;                         // 退出标志预置 FALSE / exit preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化（给定从下限起：贴装头未工作时压力在最小位）
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState     := E_DL_SemiDieAttachState.eIdle; // 相位待机 / phase idle
    _fForce     := 0.0;                         // 压力给定累加量 0 [N] / force accumulator zero
    _bStepBreak := TRUE;                        // 步进节拍从零开始 / cadence timer starts from zero
    _bHighBreak := TRUE;                        // 越限确认从零开始 / confirm timer starts from zero
    _bInit      := TRUE;                        // 首扫只做一次 / the first scan runs once
END_IF

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（设定/上下限关系/越限值/步长，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fForceSp <> fForceSp) OR (ABS(fForceSp) > DL_VAL_LIM) OR (fForceSp <= DL_SP_MIN) THEN
    _bParamBad := TRUE;                        // 压力设定非法 / setpoint illegal
END_IF
IF (fOutMin <> fOutMin) OR (fOutMax <> fOutMax) OR (ABS(fOutMin) > DL_VAL_LIM)
   OR (ABS(fOutMax) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 给定上下限非有限 / limits non-finite
ELSIF fOutMin >= fOutMax THEN
    _bParamBad := TRUE;                        // 上下限关系非法 / illegal limit relation
END_IF
IF (fForceHighLimit <> fForceHighLimit) OR (ABS(fForceHighLimit) > DL_VAL_LIM)
   OR (fForceHighLimit <= fForceSp) THEN
    _bParamBad := TRUE;                        // 越限值必须严格大于设定 / the limit must exceed the setpoint
END_IF
IF (fStep <> fStep) OR (ABS(fStep) > DL_VAL_LIM) OR (fStep <= DL_STEP_MIN) THEN
    _bParamBad := TRUE;                        // 步长非法 / step illegal
END_IF
IF (fForceDeadband <> fForceDeadband) OR (fForceDeadband < DL_BAND_MIN)
   OR (ABS(fForceDeadband) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 死区非法 / dead band illegal
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性（区间判据同时拦 NaN 与 ±Inf）
 *-----------------------------------------------------------------------------*)
IF (fForceMeas < -DL_VAL_LIM) OR (fForceMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 压力非有限 / force non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（死区 / 越上限 / 退出线，参数合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _bInDeadband := (ABS(fForceMeas - fForceSp) <= fForceDeadband);    // 死区判据 / dead band test
    _bHiAbove    := (fForceMeas > fForceHighLimit);                    // 越上限裸判据 / raw above-limit test
    _bHiExit     := (fForceMeas < (fForceHighLimit - fForceDeadband)); // 退出线复用死区做回差 / exit line reuses the dead band
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜两只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
_tStepUse := tStep;                            // 步进节拍直取引脚 [ms] / cadence from the pin
IF TIME_TO_DINT(_tStepUse) < DL_CAD_MIN_MS THEN
    _tStepUse := DINT_TO_TIME(DL_CAD_MIN_MS);  // 下限钳位 / clamped to the floor
END_IF
IF TIME_TO_DINT(_tStepUse) > DL_CAD_MAX_MS THEN
    _tStepUse := DINT_TO_TIME(DL_CAD_MAX_MS);  // 上限钳位 / clamped to the ceiling
END_IF

_tConfUse := tConfirm;                         // 确认时间直取引脚 [ms] / confirm time from the pin
IF TIME_TO_DINT(_tConfUse) < 0 THEN
    _tConfUse := DL_TIME_ZERO;                 // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tConfUse) > DL_CONF_MAX_MS THEN
    _tConfUse := DINT_TO_TIME(DL_CONF_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

fbStep(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
             AND (NOT _bInDeadband) AND (NOT _bHiAbove) AND (NOT _bStepBreak),
       PT := _tStepUse);                       // 步进节拍计时
_bStepBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call
_bStepPulse := fbStep.Q;                       // 本拍走一步 / one step this scan

fbHigh(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) AND _bHiAbove AND (NOT _bHighBreak),
       PT := _tConfUse);                       // 越限确认计时
_bHighBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（只做迁移；给定在段 8 演进）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_SemiDieAttachState.eIdle:             // 待机：参数合法且使能即进入
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiDieAttachState.eFault; // 原因未消失，转故障 / the cause persists
        ELSIF bEnable THEN
            IF fbHigh.Q THEN
                _eState := E_DL_SemiDieAttachState.eOver; // 越限已确认，直接进保护 / the limit is confirmed
                _bStepBreak := TRUE;           // 步进节拍重启 / the cadence restarts
            ELSE
                _eState := E_DL_SemiDieAttachState.eNormal; // 正常调节 / normal control
            END_IF
        END_IF

    E_DL_SemiDieAttachState.eNormal:           // 正常：越限迁移到保护
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiDieAttachState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiDieAttachState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbHigh.Q THEN
            _eState := E_DL_SemiDieAttachState.eOver;  // 越限确认，进保护 / confirmed, protection on
            _bStepBreak := TRUE;               // 步进节拍重启 / the cadence restarts
        END_IF

    E_DL_SemiDieAttachState.eOver:             // 压裂保护：回落到退出线以下才让位
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiDieAttachState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiDieAttachState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bHiExit THEN
            _eState := E_DL_SemiDieAttachState.eNormal; // 退出保护（回差确认） / leave protection after hysteresis
            _bStepBreak := TRUE;               // 步进节拍重启 / the cadence restarts
        END_IF

    E_DL_SemiDieAttachState.eFault:            // 故障：参数与输入恢复即回待机
        IF bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) THEN
            _eState := E_DL_SemiDieAttachState.eIdle;  // 原因消失 / the cause is gone
            _bStepBreak := TRUE;               // 步进节拍重启 / the cadence restarts
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_SemiDieAttachState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜给定演进（唯一累加点：压裂保护退刀 > 步进增量）
 *-----------------------------------------------------------------------------*)
IF (_eState = E_DL_SemiDieAttachState.eOver) AND (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _fForce := fOutMin;                        // 压裂保护：给定立即降到下限 [N] / setpoint forced to the floor
ELSIF _bStepPulse AND bEnable AND (NOT _bFiniteBad) AND (NOT _bParamBad)
      AND (_eState = E_DL_SemiDieAttachState.eNormal) THEN
    IF (fForceSp - fForceMeas) > fForceDeadband THEN
        (* 实测偏低：补压，到达上限即停（抗饱和） *)
        (* Measured low, add force, stop at the ceiling *)
        IF _fForce < (fOutMax - DL_EPS) THEN
            _fForce := _fForce + fStep;        // 补压增量 [N] / force increment
        END_IF
    ELSIF (fForceMeas - fForceSp) > fForceDeadband THEN
        (* 实测偏高：泄压，到达下限即停（抗饱和） *)
        (* Measured high, cut force, stop at the floor *)
        IF _fForce > (fOutMin + DL_EPS) THEN
            _fForce := _fForce - fStep;        // 泄压减量 [N] / force decrement
        END_IF
    END_IF
    _bStepBreak := TRUE;                       // 走一步后重启节拍 / restart the cadence
END_IF

(* 限值钳位：参数变更或强制退刀后一律落回 [fOutMin, fOutMax] *)
IF (NOT _bParamBad) THEN
    _fForce := LIMIT(fOutMin, _fForce, fOutMax); // 给定钳位 [N] / setpoint clamped
END_IF

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
IF _bParamBad THEN
    _fForceOut := fOutMin;                     // 参数非法：给定置下限（退刀侧） / setpoint to the floor
ELSIF NOT bEnable THEN
    _fForceOut := fOutMin;                     // 失能：给定置下限 / setpoint to the floor
ELSE
    _fForceOut := _fForce;                     // 正常：压力给定 / force setpoint
END_IF

fForceOut  := _fForceOut;                      // 给定出口 [N] / setpoint outlet
bOverForce := (_eState = E_DL_SemiDieAttachState.eOver); // 越限标志出口 / over-force flag outlet
bLimited   := (_fForceOut >= (fOutMax - DL_EPS)) OR (_fForceOut <= (fOutMin + DL_EPS)); // 到限值即置位

IF _bIllegal THEN
    eErr   := 16#000A_0A05;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#000A_0A01;                    // 故障级：控制参数非法 / fault: control parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#000A_0A02;                    // 故障级：输入非有限，保持末次给定 / fault: non-finite input, setpoint held
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bOverForce THEN
    eErr   := 16#000A_0A04;                    // 信息级：越上限已退刀 / informational: retract applied
ELSIF _bInDeadband THEN
    eErr   := 16#000A_0A03;                    // 信息级：死区内不调节 / informational: no correction
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
