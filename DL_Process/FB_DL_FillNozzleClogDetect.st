(*==============================================================================
 * 组件名称 (Component)  : FB_DL_FillNozzleClogDetect
 * 类型 (Type)           : FB（食品饮料：灌装阀堵塞/流量缺失检出）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料灌装
 * 功能 (Function)       : 多工位灌装机上单个灌装阀部分堵塞时，整机产量与总流量几乎
 *                         看不出来，只有"该阀每瓶都少装一点"——等到净含量抽检不合格
 *                         已经出了一大批。本件用两条正交判据定位坏阀：① 与同组
 *                         工位中位数比较的流量偏差（堵塞是相对量）；② 阀已开但
 *                         无流量（彻底堵死或气路不出）。偏差需连续确认 nConfirmCycles
 *                         次才置位，避免一瓶液位波动就误报；恢复也需连续确认，
 *                         否则会来回抖动。中位数由调用方按组计算后传入，本件不做
 *                         跨工位排序（避免在单阀 FB 内持有整组数据）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据容积式/等压灌装机灌装阀
 *                         堵塞与气阻失效模式、以及"同组横向比对"的偏差诊断惯例
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : rGroupMedian 必须排除本阀自身或按同组合格阀计算；
 *                         传 0 时退化为只看"无流量"判据。bClog 带确认延时，
 *                         bClogRaw 为即时判据，便于现场调参时看原始信号。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable        : BOOL ｜ 使能检测
// [IN   ] bValveOpen     : BOOL ｜ 本工位灌装阀开启（含料）
// [IN   ] rFlow         : REAL ｜ 本阀实测流量（mL/s 或 L/min，与中位数同单位）
// [IN   ] rGroupMedian  : REAL ｜ 同组合格阀流量中位数（0 表示不可用）
// [IN   ] rDevPctLimit  : REAL ｜ 负偏差阈值（%，如 8.0 表示低于中位数 8%）
// [IN   ] nConfirmCycles : INT ｜ 连续确认周期数
// [IN   ] nCycleMs      : INT  ｜ 任务周期（ms），仅用于估算堵塞持续时长
// [OUT  ] rDevPct       : REAL ｜ 相对中位数的偏差（%，负为偏少）
// [OUT  ] bClogRaw      : BOOL ｜ 即时判据（未确认）
// [OUT  ] bClog         : BOOL ｜ 确认后的堵塞
// [OUT  ] bNoFlow       : BOOL ｜ 阀开无流量（确认后）
// [OUT  ] nStreak       : INT  ｜ 当前连续异常次数
// [OUT  ] nClogCount    : DINT ｜ 累计判堵次数
// [OUT  ] nBlockMs      : DINT ｜ 本次堵塞已持续毫秒
// 调用示例 / usage:
//   fbNz(bEnable := TRUE, bValveOpen := bOpen, rFlow := rFlowMlS,
//        rGroupMedian := rMed, rDevPctLimit := 8.0, nConfirmCycles := 5,
//        nCycleMs := 50);
//   IF fbNz.bClog THEN bRejectNozzle[nIdx] := TRUE; END_IF
// 扫描周期 / scan:   灌装保持期内每周期调用；确认周期数按调用次数计
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 比较，CODESYS / TwinCAT 3 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_FillNozzleClogDetect
VAR_INPUT
    bEnable        : BOOL;
    bValveOpen     : BOOL;
    rFlow          : REAL;
    rGroupMedian   : REAL := 0.0;
    rDevPctLimit   : REAL := 8.0;
    nConfirmCycles : INT := 5;
    nCycleMs       : INT := 50;
END_VAR
VAR_OUTPUT
    rDevPct    : REAL;
    bClogRaw   : BOOL;
    bClog      : BOOL;
    bNoFlow    : BOOL;
    nStreak    : INT;
    nClogCount : DINT;
    nBlockMs   : DINT;
END_VAR
VAR
    bBad      : BOOL;
    bPrevClog : BOOL;
    nNeed     : INT;
END_VAR

rDevPct := 0.0;
bClogRaw := FALSE;
bNoFlow := FALSE;
IF nConfirmCycles < 1 THEN
    nNeed := 1;
ELSE
    nNeed := nConfirmCycles;
END_IF

IF NOT bEnable THEN
    bClog := FALSE;
    nStreak := 0;
    nBlockMs := 0;
    RETURN;
END_IF

// 只在阀开启期间判定，关闭期间流量为 0 属正常
IF NOT bValveOpen THEN
    nStreak := 0;
    nBlockMs := 0;
    bClog := FALSE;
    RETURN;
END_IF

bBad := FALSE;

// 判据 1：阀开但几乎无流量（彻底堵死/气阻/阀芯未开）
IF rFlow <= 0.0 THEN
    bNoFlow := TRUE;
    bBad := TRUE;
END_IF

// 判据 2：与同组中位数比较的负偏差（部分堵塞）
IF rGroupMedian > 0.0 THEN
    rDevPct := (rFlow - rGroupMedian) / rGroupMedian * 100.0;
    IF rDevPct <= (0.0 - ABS(rDevPctLimit)) THEN
        bBad := TRUE;
    END_IF
END_IF

bClogRaw := bBad;

IF bBad THEN
    nStreak := nStreak + 1;
    nBlockMs := nBlockMs + nCycleMs;
    IF nStreak >= nNeed THEN
        bClog := TRUE;
        IF NOT bPrevClog THEN
            nClogCount := nClogCount + 1;
        END_IF
    END_IF
ELSE
    // 恢复也要连续确认，否则单瓶波动就会把报警刷掉
    nStreak := nStreak - 1;
    IF nStreak < 0 THEN
        nStreak := 0;
    END_IF
    IF nStreak = 0 THEN
        bClog := FALSE;
        nBlockMs := 0;
    END_IF
END_IF

bPrevClog := bClog;

END_FUNCTION_BLOCK
