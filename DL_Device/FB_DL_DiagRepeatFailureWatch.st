(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagRepeatFailureWatch
 * 类型 (Type)           : FB（有状态，16 条滚动窗口）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·维修有效性
 * 功能 (Function)       :
 *   同码故障复现监控：同一故障码在 30 天窗口内再次出现，判为"维修无效"并置复现
 *   标志。只看 MTBF 看不出"修了没修好"——平均间隔被大量同类小故障拉平，掩盖了
 *   那几台反复返修的设备。本件给出"距上次同类故障天数"和窗口内次数，直接指向
 *   需要返修复核的机台。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14224 第 9 章（故障重复
 *                         发生与维修有效性评价）、EN 13306 第 9 节修复性维护闭环
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : 时间以"日计数"传入（DINT），由上层从 RTC 换算，避免绑定取时 API
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   bNewFailure : 故障上报上升沿 ；nFailCode 故障码 ；nNowDay 当前日计数
//   nWindowDays : 复现窗口 [1..365]，典型 30
// 计算口径 / formula:
//   窗口内同码条数 = Σ (code_k = code AND (now - day_k) <= window)
//   bRepeat = 条数 >= 2（含本次）
// 调用示例 / usage:
//   fbRp(bNewFailure := bFault, nFailCode := 811, nNowDay := nDay,
//        nWindowDays := 30, nRepeatCount => nCnt, bRepeatFlag => bRep,
//        nDaysSinceLast => nGap);
// 扫描周期 / 每 1 s（故障为事件）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagRepeatFailureWatch
VAR_INPUT
    bNewFailure : BOOL;
    nFailCode   : INT;
    nNowDay     : DINT;
    nWindowDays : INT;
    bReset      : BOOL;
END_VAR
VAR_OUTPUT
    nRepeatCount  : INT;    // 窗口内同码次数
    bRepeatFlag   : BOOL;   // 复现（>=2）
    nDaysSinceLast: DINT;   // 距上次同码天数（-1 表示无历史）
    nTotalFail    : DINT;   // 累计故障条数
    nOldestDay    : DINT;   // 窗口内最早一条的日计数
END_VAR
VAR
    aCode : ARRAY[1..16] OF DINT;
    aDay  : ARRAY[1..16] OF DINT;
    nHead : INT;
    i : INT;
    bPrev : BOOL;
    nW : INT;
END_VAR

// 段 1｜复位
IF bReset THEN
    FOR i := 1 TO 16 DO
        aCode[i] := 0;
        aDay[i] := 0;
    END_FOR;
    nHead := 0;
    nRepeatCount := 0;
    bRepeatFlag := FALSE;
    nDaysSinceLast := -1;
    nTotalFail := 0;
    nOldestDay := 0;
    bPrev := bNewFailure;
    RETURN;
END_IF;

// 段 2｜写入
IF bNewFailure AND (NOT bPrev) THEN
    aCode[nHead + 1] := nFailCode;
    aDay[nHead + 1] := nNowDay;
    nHead := (nHead + 1) MOD 16;
    nTotalFail := nTotalFail + 1;
END_IF;
bPrev := bNewFailure;

// 段 3｜窗口统计
IF (nWindowDays < 1) OR (nWindowDays > 365) THEN
    nW := 30;
ELSE
    nW := nWindowDays;
END_IF;
nRepeatCount := 0;
nDaysSinceLast := -1;
nOldestDay := 0;
FOR i := 1 TO 16 DO
    IF (aDay[i] > 0) AND (aCode[i] = nFailCode) THEN
        IF (nNowDay - aDay[i]) <= nW THEN
            nRepeatCount := nRepeatCount + 1;
            IF (nOldestDay = 0) OR (aDay[i] < nOldestDay) THEN
                nOldestDay := aDay[i];
            END_IF;
        END_IF;
        IF (nNowDay - aDay[i]) >= 0 THEN
            IF nDaysSinceLast < 0 THEN
                nDaysSinceLast := nNowDay - aDay[i];
            ELSIF (nNowDay - aDay[i]) < nDaysSinceLast THEN
                nDaysSinceLast := nNowDay - aDay[i];
            END_IF;
        END_IF;
    END_IF;
END_FOR;
IF nDaysSinceLast < 0 THEN
    nDaysSinceLast := -1;
END_IF;
bRepeatFlag := nRepeatCount >= 2;
END_FUNCTION_BLOCK
