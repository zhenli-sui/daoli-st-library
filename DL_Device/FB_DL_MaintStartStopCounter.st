(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintStartStopCounter
 * 类型 (Type)           : FB（启停计数 + 最小间隔去抖，跨周期保持）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 维保用启停次数统计与最近/平均连续运行时长。最小间隔去抖可滤掉
 *                         接触器抖动、变频器运行位闪烁这类「一分钟记十次启动」的假计数，
 *                         避免维保周期与保修判定被虚高次数带偏。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60050-191 对启动次数（number of
 *                         starts）与运行周期的定义、SEMI E10 设备状态分类惯例，以及
 *                         IEC 61131-3 第 3 版 TON 与边沿检测语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         不调用任何平台取时 API，时长增量由 tDelta 传入，跨平台一致。
 * 接口约定 (Contract)   : tMinGap 为「两次被计入的跳变之间的最短间隔」，≤0 表示不去抖。
 *                         去抖语义是「抑制连发」而非「延时确认」：间隔内的跳变被丢弃且
 *                         不补记，因此高频真启停（点动）须把 tMinGap 调小——这是刻意
 *                         的保守取舍（宁少记不多记）。首次跳变永远计入（bPrimed 保护），
 *                         否则上电后第一次启动会被闸门吞掉。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn      : BOOL  ｜ 使能；FALSE 时停计（不清零，输出保持当前值）
// [IN   ] bRunning : BOOL  ｜ 运行状态反馈（TRUE = 正在运行）
// [IN   ] tMinGap  : TIME  ｜ 最小计入间隔，如 T#5S；≤0 表示不去抖
// [IN   ] tDelta   : TIME  ｜ 本次调用对应的时长增量，通常等于任务周期
// [IN   ] bReset   : BOOL  ｜ 上升沿清零全部计数与运行时长
// [OUT  ] nStarts  : INT   ｜ 累计启动次数（已去抖）
// [OUT  ] nStops   : INT   ｜ 累计停止次数（已去抖）
// [OUT  ] tRunLast : TIME  ｜ 最近一次连续运行时长（运行中实时增长）
// [OUT  ] tRunAvg  : TIME  ｜ 平均连续运行时长（累计运行时长 / 启动次数）
// [OUT  ] bCounted : BOOL  ｜ TRUE = 本扫描发生了一次被计入的跳变（供上层记 SOE）
// 判定口径 / rule: 上升沿→nStarts+1 且结算一段运行时长；下降沿→nStops+1；
//   两者共用同一间隔闸门 TON(IN := NOT bHold)，计数后拉低一拍归零重计
// 调用示例 / usage: fbSS(bEn := TRUE, bRunning := bPumpRun, tMinGap := T#5S,
//   tDelta := T#20MS, bReset := FALSE);
//   IF fbSS.nStarts > 1000 THEN bServiceDue := TRUE; END_IF;   // 千次启动强制保养
// 扫描周期 / scan:  每扫描调用一次；去抖分辨率等于扫描周期，tMinGap 应远大于扫描周期
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintStartStopCounter
VAR_INPUT
    bEn      : BOOL;
    bRunning : BOOL;
    tMinGap  : TIME;
    tDelta   : TIME;
    bReset   : BOOL;
END_VAR
VAR_OUTPUT
    nStarts  : INT;
    nStops   : INT;
    tRunLast : TIME;
    tRunAvg  : TIME;
    bCounted : BOOL;
END_VAR
VAR
    tonGap   : TON;
    bPrev    : BOOL;
    bPrevRst : BOOL;
    bHold    : BOOL;
    bAllow   : BOOL;
    bPrimed  : BOOL;
    nSt      : INT;
    nSp      : INT;
    tRun     : TIME;
    tAccum   : TIME;
END_VAR

bCounted := FALSE;

IF bReset AND (NOT bPrevRst) THEN
    nSt := 0;
    nSp := 0;
    tRun := T#0S;
    tAccum := T#0S;
    bPrimed := FALSE;
    bPrev := bRunning;
    bPrevRst := bReset;
    tonGap(IN := FALSE, PT := tMinGap);
    nStarts := 0;
    nStops := 0;
    tRunLast := T#0S;
    tRunAvg := T#0S;
    RETURN;
END_IF;
bPrevRst := bReset;

bHold := FALSE;                                  (* 上一扫描若计数，本扫描放开计时 *)

IF bEn THEN
    bAllow := bPrimed OR (tMinGap <= T#0S) OR tonGap.Q;

    IF bRunning AND (NOT bPrev) THEN
        IF bAllow THEN
            nSt := nSt + 1;
            tAccum := tAccum + tRun;             (* 结算上一段连续运行 *)
            tRun := T#0S;
            bCounted := TRUE;
            bHold := TRUE;
            bPrimed := TRUE;
        END_IF;
    ELSIF (NOT bRunning) AND bPrev THEN
        IF bAllow THEN
            nSp := nSp + 1;
            bCounted := TRUE;
            bHold := TRUE;
            bPrimed := TRUE;
        END_IF;
    ELSE
        ;                                        (* 无跳变 *)
    END_IF;

    IF bRunning AND (tDelta > T#0S) THEN
        tRun := tRun + tDelta;
    END_IF;

    bPrev := bRunning;
END_IF;

tonGap(IN := NOT bHold, PT := tMinGap);

nStarts := nSt;
nStops := nSp;
tRunLast := tRun;
IF nSt > 0 THEN
    tRunAvg := (tAccum + tRun) / nSt;
ELSE
    tRunAvg := T#0S;
END_IF;

END_FUNCTION_BLOCK
