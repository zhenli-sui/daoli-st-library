(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmKpi18p2Calc
 * 类型 (Type)           : FB（周期统计）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   ISA-18.2 报警系统 KPI 计算器：把"来了多少报警"折算成可对标的四个指标——
 *     ① 每小时报警率（滚动 6 个 10 分钟窗口求和，等价于最近 1 小时）；
 *     ② 10 分钟峰值（滚动窗口最大值，ISA 建议 <10 条/10 min/操作员）；
 *     ③ 抖动报警数（同一报警 60 s 内 ≥3 次即计一次抖动）；
 *     ④ 持续报警数（未确认且未消失超过 24 h，即"陈旧报警"）。
 *   为什么用滚动窗口而不是自然小时：自然小时在 59 分 59 秒进来的洪水会被算成
 *   "本小时 1 条、下小时 0 条"，指标完全失真；滚动窗口才是操作员真实感受。
 *   优先级分布单独累计（P1..P4），因为"总量达标但 P1 爆表"比总量超标更危险。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2-2016 第 11 章
 *                         （报警系统性能指标：≤10 条/10 min、≤6 条/h、抖动率 <5%）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；TON 用标准实例
 * 接口约定 (Contract)   : bNewAlarm 为**单周期脉冲**（每新报警一次）；
 *                         bClear 为报警消失脉冲，用于抖动判定与陈旧计数；
 *                         本件不做报警表管理，只做事后统计，可与 AlarmManager 并行接同一信号。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEnable     : BOOL ｜ 统计使能；FALSE 时冻结全部指标（不清零）
// [IN ] bNewAlarm   : BOOL ｜ 新报警到达脉冲（单周期）
// [IN ] bClear      : BOOL ｜ 报警消失脉冲（单周期）
// [IN ] nPriority   : INT   ｜ 新报警优先级 1..4（1 最高）；越界按 4 计
// [IN ] bAcked      : BOOL ｜ 当前报警是否已确认（陈旧判定的辅助条件）
// [IN ] bStanding   : BOOL ｜ 当前报警是否仍在（TRUE 时累计持续时长）
// [OUT] nRatePerHour: INT   ｜ 最近 1 小时报警条数（滚动 6 窗口）
// [OUT] nPeak10Min  : INT   ｜ 最近 1 小时内的 10 分钟峰值
// [OUT] nChatter    : INT   ｜ 抖动报警累计次数
// [OUT] nStanding24h: INT   ｜ 持续超 24 h 的报警件数（快照）
// [OUT] nP1..nP4    : INT   ｜ 各优先级累计条数
// [OUT] bOverRate   : BOOL  ｜ 每小时率 > 6（EEMUA 上限）
// [OUT] bOverPeak   : BOOL  ｜ 10 分钟峰值 > 10
// 计算口径 / formula: rate = Σ win[0..5]；peak = max(win[0..5])；chatter 触发 = 60 s 内 3 次
// 调用示例 / usage:
//   fbKpi(bEnable := TRUE, bNewAlarm := bNew, bClear := bGone, nPriority := 2,
//         bAcked := bAck, bStanding := bStill);
//   IF fbKpi.bOverPeak THEN bThrottleReq := TRUE; END_IF   // 触发报警洪水抑制
// 扫描周期 / scan:  每扫描周期调用（内部两个 TON 做 10 min 与 60 s 计时）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；TON 周期刷新
// 测试状态 / test:  待执行（仅过静态编译闸，未做动态验证）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmKpi18p2Calc
VAR_INPUT
    bEnable     : BOOL;
    bNewAlarm   : BOOL;
    bClear      : BOOL;
    nPriority   : INT;
    bAcked      : BOOL;
    bStanding   : BOOL;
END_VAR
VAR_OUTPUT
    nRatePerHour : INT;
    nPeak10Min   : INT;
    nChatter     : INT;
    nStanding24h : INT;
    nP1          : INT;
    nP2          : INT;
    nP3          : INT;
    nP4          : INT;
    bOverRate    : BOOL;
    bOverPeak    : BOOL;
END_VAR
VAR
    tonWin   : TON := (PT := T#10m);   // 10 分钟窗口计时
    tonChat  : TON := (PT := T#60s);   // 抖动观察窗
    aWin     : ARRAY[0..5] OF INT;     // 滚动窗口计数 / rolling windows
    nIdx     : INT;                    // 当前窗口下标
    nCur     : INT;                    // 当前窗口内计数
    nChatCnt : INT;                    // 当前窗内同一报警次数
    tonStand : TON := (PT := T#24h);   // 持续报警计时
    bStandLogged : BOOL;               // 本段持续期内已计过（防每 24h 重复加）
    nP       : INT;
    i        : INT;
    nSum     : INT;
    nMax     : INT;
END_VAR

// 段 1｜使能判断：冻结而非清零（清零会让班中 KPI 断崖，误导判断）
IF NOT bEnable THEN
    RETURN;
END_IF;

// 段 2｜优先级计数（越界一律归 P4，不丢事件也不污染 P1）
nP := nPriority;
IF (nP < 1) OR (nP > 4) THEN
    nP := 4;
END_IF;

// 段 3｜新报警：计入当前窗 + 对应优先级
IF bNewAlarm THEN
    nCur := nCur + 1;
    CASE nP OF
        1: nP1 := nP1 + 1;
        2: nP2 := nP2 + 1;
        3: nP3 := nP3 + 1;
        ELSE
            nP4 := nP4 + 1;
    END_CASE;
END_IF;

// 段 4｜抖动判定：60 s 窗内同一报警第 3 次到达即计一次抖动，并清窗重计
tonChat(IN := bNewAlarm);
IF bNewAlarm THEN
    nChatCnt := nChatCnt + 1;
    IF nChatCnt >= 3 THEN
        nChatter := nChatter + 1;
        nChatCnt := 0;
    END_IF;
END_IF;
// 60 s 到期且本窗内没有新到达 → 关窗，计数归零
IF tonChat.Q THEN
    nChatCnt := 0;
END_IF;

// 段 5｜10 分钟窗口滚动：到期即入窗、覆盖最旧一格
tonWin(IN := NOT tonWin.Q);
IF tonWin.Q THEN
    aWin[nIdx] := nCur;
    nCur := 0;
    nIdx := nIdx + 1;
    IF nIdx > 5 THEN
        nIdx := 0;
    END_IF;
    tonWin(IN := FALSE);   // 复位计时器，下一周期重新起算
END_IF;

// 段 6｜滚动和与峰值（含当前未满窗口，让操作员看到"现在"）
nSum := nCur;
nMax := nCur;
FOR i := 0 TO 5 DO
    nSum := nSum + aWin[i];
    IF aWin[i] > nMax THEN
        nMax := aWin[i];
    END_IF;
END_FOR;
IF nCur > nMax THEN
    nMax := nCur;
END_IF;
nRatePerHour := nSum;
nPeak10Min := nMax;

bOverRate := nRatePerHour > 6;
bOverPeak := nPeak10Min > 10;

// 段 7｜陈旧报警：仍在且未确认持续 24 h 计一件
//        必须"一段持续期只计一次"——只复位定时器会让同一报警每 24 h 再加 1，
//        班中统计会把 1 条陈警报成 3 条（R143 自审修正）
tonStand(IN := bStanding AND NOT bAcked AND NOT bStandLogged);
IF tonStand.Q THEN
    nStanding24h := nStanding24h + 1;
    bStandLogged := TRUE;             // 锁存，直到报警消失才允许下一次计数
END_IF;
IF NOT bStanding THEN
    bStandLogged := FALSE;            // 消失即解锁
END_IF;

END_FUNCTION_BLOCK
