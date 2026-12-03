(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmDeviationTimer
 * 类型 (Type)           : FB（偏差监督：|PV−SP| 越限持续计时）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       : 调节回路的"偏差报警"与"偏差超时"是两件事：前者是
 *                         瞬时的（偏差超限就报），后者是持续的（偏差一直不
 *                         回来，说明执行机构卡涩、阀门堵、或 PID 输出饱和）。
 *                         本件专做后者：偏差超过 rDevLimit 并持续 tConfirm 才
 *                         报，复位用独立死区（避免在限值附近反复翻转），并输出
 *                         已持续秒数供"偏差时长"统计。带符号偏差一并给出，
 *                         便于判断是"调不上去"还是"压不下来"。
 *                         现场价值：把"回路失效"与"瞬时扰动"分开，减少无谓
 *                         的仪表校验工单。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据控制回路性能监督（偏差
 *                         持续超限）与 ISA-18.2 报警设计实践独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 置位用 rDevLimit，复位回退 rDeadband（须 ≥0 且
 *                         < rDevLimit，否则判整定无效）。带符号偏差 = PV − SP，
 *                         正=偏高。bEnable=FALSE 时清零计时（如手动模式）。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rPV       : REAL ｜ 过程量
// [IN   ] rSP       : REAL ｜ 设定值
// [IN   ] rDevLimit : REAL ｜ 偏差限（正数，工程单位）
// [IN   ] rDeadband : REAL ｜ 复位死区（0 ≤ 死区 < 限值）
// [IN   ] tConfirm  : TIME ｜ 持续确认时间，建议 10~120s
// [IN   ] bEnable   : BOOL ｜ 使能（FALSE 时清零，用于手动模式）
// [OUT  ] rDev      : REAL ｜ 带符号偏差（PV − SP）
// [OUT  ] bDeviating: BOOL ｜ 偏差当前超限
// [OUT  ] bAlarm    : BOOL ｜ 偏差超时报警
// [OUT  ] rDevSec   : REAL ｜ 已持续超限时长（s）
// [OUT  ] nDir      : INT  ｜ 1 偏高 / −1 偏低 / 0 正常
// [OUT  ] bValid    : BOOL ｜ 入参可用
// 调用示例 / usage: fbDev(rPV := rFlowPV, rSP := rFlowSP, rDevLimit := 2.5,
//     rDeadband := 0.4, tConfirm := T#30S, bEnable := bAutoMode);
//   IF fbDev.bAlarm THEN 报"流量回路偏差超时，检查调节阀" END_IF
// 扫描周期 / scan:   有状态（TON + 越限记忆）；每周期调用，周期 100~500ms
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmDeviationTimer
VAR_INPUT
    rPV       : REAL;
    rSP       : REAL;
    rDevLimit : REAL;
    rDeadband : REAL;
    tConfirm  : TIME;
    bEnable   : BOOL;
END_VAR
VAR_OUTPUT
    rDev       : REAL;
    bDeviating : BOOL;
    bAlarm     : BOOL;
    rDevSec    : REAL;
    nDir       : INT;
    bValid     : BOOL;
END_VAR
VAR
    tmDev   : TON;
    bCond   : BOOL;
    rAbsDev : REAL;
END_VAR

bValid := (rDevLimit > 0.0) AND (rDeadband >= 0.0) AND (rDeadband < rDevLimit);

rDev := rPV - rSP;
rAbsDev := ABS(rDev);

IF bValid AND bEnable THEN

    (* 1) 置位/复位分离：超限置位，回退死区才复位 *)
    IF bDeviating THEN
        bCond := rAbsDev > (rDevLimit - rDeadband);
    ELSE
        bCond := rAbsDev > rDevLimit;
    END_IF
    bDeviating := bCond;

    (* 2) 方向：仅在超限时给，正常时归零 *)
    IF bCond THEN
        IF rDev > 0.0 THEN
            nDir := 1;
        ELSE
            nDir := -1;
        END_IF
    ELSE
        nDir := 0;
    END_IF

    (* 3) 持续计时 *)
    tmDev(IN := bCond, PT := tConfirm);
    bAlarm := tmDev.Q;
    rDevSec := TIME_TO_REAL(tmDev.ET) / 1000.0;
ELSE
    (* 4) 非使能/整定无效：清零，不留残态 *)
    bDeviating := FALSE;
    bAlarm := FALSE;
    nDir := 0;
    rDevSec := 0.0;
    tmDev(IN := FALSE, PT := tConfirm);
END_IF

END_FUNCTION_BLOCK
