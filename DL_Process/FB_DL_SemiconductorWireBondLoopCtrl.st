(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SemiconductorWireBondLoopCtrl
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Semiconductor
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / LIMIT / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 半导体封装·引线键合弧高控制
 * 功能一句话 (Summary)  : 按键合弧高实测与设定的偏差，分段给出劈刀下降速度给定：
 *                         接近焊盘前高速、接近键合点前减速，并按弧高偏差修正落点深度。
 *
 * 本件存在的意义 (Why this unit exists)
 *   引线键合（Wire Bond）的弧高（Loop Height）决定线弧是否碰触相邻引脚：弧高
 *   过高会短路、过低会塌线。库内 FB_DL_LineInterp2Axis 管两轴插补、
 *   FB_DL_SemiconductorDieAttachForceCtrl 管贴装压力，都不解「同一行程内分三段
 *   变速、且按弧高偏差反向修正落点深度」这条键合专有律。本件只出速度给定与
 *   深度修正量，不碰伺服轴。
 *
 * 三段变速律 (Three-segment speed law)
 *   以「距焊盘剩余行程」fTravelLeft 为自变量分三段：
 *     剩余 > fSlowZone  → 高速段 fSpeedFast
 *     fSlowZone >= 剩余 > fCreepZone → 减速段 fSpeedMid
 *     剩余 <= fCreepZone → 蠕行段 fSpeedCreep（保证落点精度）
 *   段切换带回差（用 fCreepZone 与 fSlowZone 的边界自身做回差），避免在边界上抖动。
 *
 * 弧高偏差修正 (Loop-height correction)
 *   弧高实测 < 设定 − 死区 → 深度修正量 +fDepthStep（压低弧高）；
 *   弧高实测 > 设定 + 死区 → 深度修正量 −fDepthStep（抬高弧高）。
 *   修正量钳在 [fDepthMin, fDepthMax]，到限值即停止累加（抗饱和）。
 *
 * 边界安全 (Boundary)
 *   ① fSpeedCreep <= 0、fSpeedMid < fSpeedCreep、fSpeedFast < fSpeedMid、
 *      fSlowZone <= fCreepZone、任一参数非有限 → 故障 0B01、速度给定置 0（停刀）；
 *   ② fLoopMeas 非有限 → 故障 0B02、**保持末次深度修正量**（坏值不得改深度，
 *      否则整批线弧报废，与①方向相反，两条并列写死）；
 *   ③ 蠕行段 → 信息 0B03，报告已到落点精度区；
 *   ④ 修正量到限值 → 信息 0B04，报告抗饱和生效；
 *   ⑤ 失能 → eIdle、速度给定置 0、修正量清零（逐项赋）；
 *   ⑥ 单只 TON 做节拍（深度修正步进），在主体前部无条件刷新；
 *   ⑦ CASE 落 ELSE 置 0B05 并回 eFault。
 *
 * 错误码    : 16#000B_0B03 已进蠕行段（落点精度区）——信息级
 *             16#000B_0B04 深度修正量已到限值——信息级，抗饱和生效
 *             16#000B_0B01 速度参数非法（分段关系倒挂）——故障级，速度置 0
 *             16#000B_0B02 弧高输入非有限，保持末次修正量——故障级
 *             16#000B_0B05 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 0B01 用 / 0B02 用 / 0B03 用 / 0B04 用 / 0B05 用
 * 状态机    : E_DL_SemiWireBondState（eIdle / eRun / eCreep / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；fTravelLeft 由外部插补器给出剩余行程
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbWireBond(fTravelLeft := 120.0, fLoopMeas := 85.0, bEnable := TRUE);
 *             fSpeedOut 送劈刀下降速度给定，fDepthOut 送落点深度修正。
 * 验收向量  : V1 剩余 500（> 慢速区 200）→ fSpeedOut = fSpeedFast
 *             V2 剩余 150（介于两区之间）→ fSpeedOut = fSpeedMid
 *             V3 剩余 20（<= 蠕行区 50）→ fSpeedOut = fSpeedCreep，eErr = 0B03
 *             V4 弧高 80.0（< 85.0 − 0.5）、步长 0.1 → 每步修正量 +0.1
 *             V5 V4 持续到修正量 = fDepthMax → bDepthLimited = TRUE，eErr = 0B04
 *             V6 fSpeedMid = 5（< 蠕行 10）→ 0B01，fSpeedOut = 0，bValid = FALSE
 *             V7 fLoopMeas = NaN → 0B02，修正量保持上一拍值
 *             V8 bEnable 落 → eIdle，fSpeedOut = 0，fDepthOut = 0
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             单只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 半导体封测包 · 设备层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_SemiWireBondState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 键合下降相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_SemiWireBondState :
(
    eIdle  := 0,       // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    eRun   := 10,      // 高速/减速段：按剩余行程分段 / Run, speed segment by remaining travel
    eCreep := 20,      // 蠕行段：落点精度区 / Creep, landing accuracy zone
    eFault := 99       // 故障：参数非法或输入非有限 / Fault, illegal parameter or non-finite input
);
END_TYPE

FUNCTION_BLOCK FB_DL_SemiconductorWireBondLoopCtrl
VAR_INPUT
    fTravelLeft    : REAL := 500.0;             // 距焊盘剩余行程 [um] / remaining travel to the pad [um]
    fLoopMeas      : REAL := 85.0;              // 弧高实测 [um] / measured loop height [um]
    fLoopSp        : REAL := 85.0;              // 弧高设定 [um] / loop height setpoint [um]
    fLoopDeadband  : REAL := 0.5;               // 弧高死区半宽 [um]，须 >= 0 / loop dead band half width [um]
    fSpeedCreep    : REAL := 10.0;              // 蠕行段速度 [um/s]，须 > 0 / creep speed [um/s]
    fSpeedMid      : REAL := 60.0;              // 减速段速度 [um/s]，须 > fSpeedCreep / mid speed [um/s]
    fSpeedFast     : REAL := 300.0;             // 高速段速度 [um/s]，须 > fSpeedMid / fast speed [um/s]
    fCreepZone     : REAL := 50.0;              // 蠕行区行程 [um]，须 > 0 / creep zone travel [um]
    fSlowZone      : REAL := 200.0;             // 减速区行程 [um]，须 > fCreepZone / slow zone travel [um]
    fDepthStep     : REAL := 0.1;               // 深度修正步长 [um]，须 > 0 / depth correction step [um]
    fDepthMin      : REAL := -5.0;              // 修正量下限 [um] / correction floor [um]
    fDepthMax      : REAL := 5.0;               // 修正量上限 [um]，须 > fDepthMin / correction ceiling [um]
    tStep          : TIME := T#100MS;           // 修正步进节拍 [ms] / correction cadence [ms]
    bEnable        : BOOL;                      // 使能 / enable
END_VAR
VAR_OUTPUT
    fSpeedOut      : REAL;                      // 劈刀下降速度给定 [um/s] / capillary descent speed setpoint [um/s]
    fDepthOut      : REAL;                      // 落点深度修正量 [um] / landing depth correction [um]
    bCreepZone     : BOOL;                      // 已进蠕行段 / inside the creep zone
    bDepthLimited  : BOOL;                      // 修正量已到限值 / correction sits at its limit
    eErr           : UDINT;                     // 错误码，0 表示无错 / error code, 0 means no error
    bError         : BOOL;                      // 故障级标志 / fault-class flag
    bValid         : BOOL;                      // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbStep         : TON;                       // 修正步进计时，段 6 无条件刷新 [ms] / correction cadence timer
    _eState        : E_DL_SemiWireBondState := E_DL_SemiWireBondState.eIdle; // 当前相位 / current phase
    _bInit         : BOOL := FALSE;             // 首扫标志 / first-scan flag
    _bParamBad     : BOOL;                      // 参数非法标志 / illegal parameter flag
    _bFiniteBad    : BOOL;                      // 输入非有限标志 / non-finite input flag
    _bIllegal      : BOOL;                      // 非法状态标志 / illegal state flag
    _bStepBreak    : BOOL;                      // 步进计时器断输入一拍 / step timer one-scan break
    _bStepPulse    : BOOL;                      // 本拍走一步 / one step this scan
    _bInDeadband   : BOOL;                      // 弧高在死区内 / loop height inside the dead band
    _bDepthLim     : BOOL;                      // 修正量到限值 / correction at its limit
    _tStepUse      : TIME := T#100MS;           // 生效节拍 [ms]，已钳位 / effective cadence, clamped
    _fDepth        : REAL;                      // 深度修正累加保持量 [um] / held depth correction [um]
    _fSpeedOut     : REAL;                      // 速度给定暂存 [um/s] / speed staging [um/s]
    _fDepthOut     : REAL;                      // 修正量输出暂存 [um] / correction staging [um]
END_VAR
VAR CONSTANT
    DL_VAL_LIM     : REAL := 1.0E6;             // 有限性判定的绝对值上限 / finiteness ceiling
    DL_SPEED_MIN   : REAL := 0.0;               // 速度下限，须严格大于 / speed floor
    DL_ZONE_MIN    : REAL := 0.0;               // 行程区下限，须严格大于 / zone floor
    DL_STEP_MIN    : REAL := 0.0;               // 步长下限，须严格大于 / step floor
    DL_BAND_MIN    : REAL := 0.0;               // 死区下限 / dead band floor
    DL_EPS         : REAL := 1.0E-6;            // 浮点比较容差 / float comparison tolerance
    DL_CAD_MIN_MS  : DINT := 10;                // 节拍下限 [ms] / cadence floor [ms]
    DL_CAD_MAX_MS  : DINT := 60000;             // 节拍上限 [ms] / cadence ceiling [ms]
    DL_TIME_ZERO   : TIME := T#0MS;             // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出与累加量在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr          := 16#0000_0000;                // 错误码每拍重算 / error code recomputed every scan
bError        := FALSE;                       // 故障标志每拍重算 / fault flag recomputed
bValid        := FALSE;                       // 可用标志每拍重算 / usable flag recomputed
bCreepZone    := FALSE;                       // 蠕行标志每拍重算 / creep flag recomputed
bDepthLimited := FALSE;                       // 限值标志每拍重算 / limited flag recomputed
_bParamBad    := FALSE;                       // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad   := FALSE;                       // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal     := FALSE;                       // 非法状态标志预清零 / illegal state flag pre-cleared
_bStepPulse   := FALSE;                       // 步进脉冲预置 FALSE / step pulse preset FALSE
_bInDeadband  := FALSE;                       // 死区标志预置 FALSE / dead band flag preset FALSE
_bDepthLim    := FALSE;                       // 限值标志预置 FALSE / limit flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化（修正量从 0 起：未键合时不带历史偏差）
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState     := E_DL_SemiWireBondState.eIdle; // 相位待机 / phase idle
    _fDepth     := 0.0;                        // 深度修正累加量 0 [um] / correction accumulator zero
    _bStepBreak := TRUE;                       // 节拍从零开始 / cadence timer starts from zero
    _bInit      := TRUE;                       // 首扫只做一次 / the first scan runs once
END_IF

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（三段速度关系 / 两区行程关系 / 步长 / 上下限，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fSpeedCreep <> fSpeedCreep) OR (ABS(fSpeedCreep) > DL_VAL_LIM) OR (fSpeedCreep <= DL_SPEED_MIN) THEN
    _bParamBad := TRUE;                       // 蠕行速度非法 / creep speed illegal
END_IF
IF (fSpeedMid <> fSpeedMid) OR (ABS(fSpeedMid) > DL_VAL_LIM) OR (fSpeedMid <= fSpeedCreep) THEN
    _bParamBad := TRUE;                       // 减速速度必须严格大于蠕行速度 / mid speed must exceed creep
END_IF
IF (fSpeedFast <> fSpeedFast) OR (ABS(fSpeedFast) > DL_VAL_LIM) OR (fSpeedFast <= fSpeedMid) THEN
    _bParamBad := TRUE;                       // 高速必须严格大于减速速度 / fast speed must exceed mid
END_IF
IF (fCreepZone <> fCreepZone) OR (ABS(fCreepZone) > DL_VAL_LIM) OR (fCreepZone <= DL_ZONE_MIN) THEN
    _bParamBad := TRUE;                       // 蠕行区非法 / creep zone illegal
END_IF
IF (fSlowZone <> fSlowZone) OR (ABS(fSlowZone) > DL_VAL_LIM) OR (fSlowZone <= fCreepZone) THEN
    _bParamBad := TRUE;                       // 减速区必须严格大于蠕行区 / slow zone must exceed creep zone
END_IF
IF (fDepthStep <> fDepthStep) OR (ABS(fDepthStep) > DL_VAL_LIM) OR (fDepthStep <= DL_STEP_MIN) THEN
    _bParamBad := TRUE;                       // 步长非法 / step illegal
END_IF
IF (fDepthMin <> fDepthMin) OR (fDepthMax <> fDepthMax) OR (ABS(fDepthMin) > DL_VAL_LIM)
   OR (ABS(fDepthMax) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                       // 修正上下限非有限 / correction limits non-finite
ELSIF fDepthMin >= fDepthMax THEN
    _bParamBad := TRUE;                       // 上下限关系非法 / illegal limit relation
END_IF
IF (fLoopDeadband <> fLoopDeadband) OR (fLoopDeadband < DL_BAND_MIN)
   OR (ABS(fLoopDeadband) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                       // 死区非法 / dead band illegal
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性（弧高与剩余行程都要有限）
 *-----------------------------------------------------------------------------*)
IF (fLoopMeas < -DL_VAL_LIM) OR (fLoopMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                      // 弧高非有限 / loop height non-finite
END_IF
IF (fTravelLeft < -DL_VAL_LIM) OR (fTravelLeft > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                      // 剩余行程非有限 / remaining travel non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（弧高死区，参数合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _bInDeadband := (ABS(fLoopMeas - fLoopSp) <= fLoopDeadband); // 弧高死区判据 / loop dead band test
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜节拍计时器无条件刷新
 *-----------------------------------------------------------------------------*)
_tStepUse := tStep;                            // 节拍直取引脚 [ms] / cadence from the pin
IF TIME_TO_DINT(_tStepUse) < DL_CAD_MIN_MS THEN
    _tStepUse := DINT_TO_TIME(DL_CAD_MIN_MS); // 下限钳位 / clamped to the floor
END_IF
IF TIME_TO_DINT(_tStepUse) > DL_CAD_MAX_MS THEN
    _tStepUse := DINT_TO_TIME(DL_CAD_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

fbStep(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
             AND (NOT _bInDeadband) AND (NOT _bStepBreak),
       PT := _tStepUse);                       // 修正步进计时
_bStepBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call
_bStepPulse := fbStep.Q;                       // 本拍走一步 / one step this scan

(*------------------------------------------------------------------------------
 * 段 7｜相位机（按剩余行程进/出蠕行段）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_SemiWireBondState.eIdle:              // 待机：参数合法且使能即进入
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiWireBondState.eFault; // 原因未消失，转故障 / the cause persists
        ELSIF bEnable THEN
            IF fTravelLeft <= fCreepZone THEN
                _eState := E_DL_SemiWireBondState.eCreep; // 已在蠕行区 / already in the creep zone
            ELSE
                _eState := E_DL_SemiWireBondState.eRun;   // 进高速/减速段 / enter the run segment
            END_IF
        END_IF

    E_DL_SemiWireBondState.eRun:               // 运行段：进入蠕行区即迁移
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiWireBondState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiWireBondState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fTravelLeft <= fCreepZone THEN
            _eState := E_DL_SemiWireBondState.eCreep; // 进蠕行段 / enter the creep zone
        END_IF

    E_DL_SemiWireBondState.eCreep:             // 蠕行段：回到减速区以上才退出（边界自带回差）
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiWireBondState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiWireBondState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fTravelLeft > fSlowZone THEN
            _eState := E_DL_SemiWireBondState.eRun;   // 已退出到减速区以上 / left above the slow zone
        END_IF

    E_DL_SemiWireBondState.eFault:             // 故障：参数与输入恢复即回待机
        IF bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) THEN
            _eState := E_DL_SemiWireBondState.eIdle;  // 原因消失 / the cause is gone
            _bStepBreak := TRUE;               // 节拍重启 / the cadence restarts
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_SemiWireBondState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜深度修正量演进（唯一累加点，到限值即停＝抗饱和）
 *-----------------------------------------------------------------------------*)
IF _bStepPulse AND bEnable AND (NOT _bFiniteBad) AND (NOT _bParamBad)
   AND (_eState <> E_DL_SemiWireBondState.eIdle) THEN
    IF (fLoopSp - fLoopMeas) > fLoopDeadband THEN
        (* 弧高偏低：压低弧高，到达上限即停 *)
        (* Loop too low, push it down, stop at the ceiling *)
        IF _fDepth < (fDepthMax - DL_EPS) THEN
            _fDepth := _fDepth + fDepthStep;  // 修正增量 [um] / correction increment
        END_IF
    ELSIF (fLoopMeas - fLoopSp) > fLoopDeadband THEN
        (* 弧高偏高：抬高弧高，到达下限即停 *)
        (* Loop too high, raise it, stop at the floor *)
        IF _fDepth > (fDepthMin + DL_EPS) THEN
            _fDepth := _fDepth - fDepthStep;  // 修正减量 [um] / correction decrement
        END_IF
    END_IF
    _bStepBreak := TRUE;                       // 走一步后重启节拍 / restart the cadence
END_IF

(* 限值钳位：参数变更后一律落回 [fDepthMin, fDepthMax] *)
IF (NOT _bParamBad) THEN
    _fDepth := LIMIT(fDepthMin, _fDepth, fDepthMax); // 修正量钳位 [um] / correction clamped
END_IF

_bDepthLim := (_fDepth >= (fDepthMax - DL_EPS)) OR (_fDepth <= (fDepthMin + DL_EPS)); // 到限值判据

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
IF _bParamBad OR (NOT bEnable) THEN
    _fSpeedOut := 0.0;                         // 参数非法或失能：停刀 [um/s] / stop the capillary
ELSE
    IF _eState = E_DL_SemiWireBondState.eCreep THEN
        _fSpeedOut := fSpeedCreep;             // 蠕行段速度 [um/s] / creep speed
    ELSIF fTravelLeft > fSlowZone THEN
        _fSpeedOut := fSpeedFast;              // 高速段速度 [um/s] / fast speed
    ELSE
        _fSpeedOut := fSpeedMid;               // 减速段速度 [um/s] / mid speed
    END_IF
END_IF

IF _bParamBad THEN
    _fDepthOut := 0.0;                         // 参数非法：修正量清零 / correction cleared
ELSIF NOT bEnable THEN
    _fDepthOut := 0.0;                         // 失能：修正量清零 / correction cleared
ELSE
    _fDepthOut := _fDepth;                     // 正常：修正量 / correction
END_IF

fSpeedOut     := _fSpeedOut;                   // 速度给定出口 [um/s] / speed outlet
fDepthOut     := _fDepthOut;                   // 修正量出口 [um] / correction outlet
bCreepZone    := (_eState = E_DL_SemiWireBondState.eCreep); // 蠕行标志出口 / creep flag outlet
bDepthLimited := _bDepthLim AND bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad); // 限值标志出口

IF _bIllegal THEN
    eErr   := 16#000B_0B05;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#000B_0B01;                    // 故障级：速度参数非法 / fault: speed parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#000B_0B02;                    // 故障级：输入非有限，保持末次修正量 / fault: non-finite input
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bCreepZone THEN
    eErr   := 16#000B_0B03;                    // 信息级：已进蠕行段 / informational: creep zone
ELSIF bDepthLimited THEN
    eErr   := 16#000B_0B04;                    // 信息级：修正量到限值 / informational: correction limited
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
