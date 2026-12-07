(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmRateGovernor
 * 类型 (Type)           : FB（功能块，带状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·洪水抑制
 * 功能 (Function)       :
 *   报警率令牌桶限流：按每分钟允许条数补令牌，突发上限由桶容量约束。
 *   为什么用令牌桶而不是固定窗口计数：固定窗口在窗口边界会放行双倍流量
 *   （上一窗口末尾 + 下一窗口开头），ISA-18.2 的 10 条/分钟目标会被周期性突破；
 *   令牌桶没有边界效应，且天然允许短时突发（开停车瞬间）。
 *   被限流的报警不是丢弃，是计数（nDropped）并交给上层决定“汇总为一条”还是“延后上屏”，
 *   本件只做准入判断，不做显示策略——显示归报警服务，混在一起会导致审计困难。
 *   补令牌按调用周期累加而不是读系统时钟：PLC 上没有可信墙钟，读时钟会在时钟同步跳变时炸桶。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 8/9/10/11 章、IEC 62682、EEMUA 191 第 4/6/7 节、NAMUR NA 102、GB/T 21109（过程工业安全仪表系统）、IEC 61508-1 表 A.1（诊断覆盖率）、ISO 14224（设备可靠性数据）、GB/T 19001 第 8.5 节（维护与不合格控制）；ISA-18.2 第 9.3 节（报警率目标 ≤10 条/10 min/操作员，瞬时 ≤10 条/min）、EEMUA 191 第 4 节（可容忍报警率）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : FB 有状态；fCycleS 必须与实际调用周期一致；参数越界时本周期不放行且不补令牌
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bNewAlarm     : BOOL                     ｜ 本周期有一条新报警待准入
// [IN  ] fCycleS       : REAL                     ｜ 调用周期 s（须与实际任务周期一致）
// [IN  ] fRatePerMin   : REAL                     ｜ 允许速率 条/min（ISA-18.2 目标 10）
// [IN  ] nBurst        : INT                      ｜ 突发桶容量 条（典型 15~30）
// [OUT ] bPass         : BOOL                     ｜ 本周期该报警放行
// [OUT ] bThrottled    : BOOL                     ｜ 令牌已空（处于限流态）
// [OUT ] fTokens       : REAL                     ｜ 当前令牌数
// [OUT ] nDropped      : INT                      ｜ 累计被限流条数
// 计算口径 / formula: tok += rate/60×Δt（上限 burst）；new AND tok≥1 → tok−1 且放行
// 调用示例 / usage:
//   fbGov(bNewAlarm := bAlarm, fCycleS := 0.1, fRatePerMin := 10.0, nBurst := 20,
//          bPass => bPass, bThrottled => bThr, fTokens => fTok, nDropped => nDrop);
//   // 10 条/min、周期 0.1 s → 每周期补 0.0167 个令牌；桶 20 允许开停车瞬间 20 条连发
//   // 洪水时第 21 条起 bPass=FALSE，nDropped 累加，上层据此汇总成一条“XX 区报警洪水”
// 扫描周期 / scan:  报警处理任务每周期调用；补令牌按 fCycleS 累加，与扫描周期解耦
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmRateGovernor
VAR_INPUT
    bNewAlarm      : BOOL;
    fCycleS        : REAL;
    fRatePerMin    : REAL;
    nBurst         : INT;
END_VAR
VAR_OUTPUT
    bPass          : BOOL;
    bThrottled     : BOOL;
    fTokens        : REAL;
    nDropped       : INT;
END_VAR
VAR
    fTok           : REAL;
    bInit          : BOOL;
    nDrop          : INT;
END_VAR
bPass := FALSE;
bThrottled := FALSE;

// 段 1｜参数域：越界时冻结（不放行、不补令牌），避免用错参数把报警全堵死
IF (fCycleS <= 0.0) OR (fCycleS > 10.0) THEN
    fTokens := fTok;
    nDropped := nDrop;
    RETURN;
END_IF;
IF (fRatePerMin <= 0.0) OR (nBurst < 1) OR (nBurst > 200) THEN
    fTokens := fTok;
    nDropped := nDrop;
    RETURN;
END_IF;

// 段 2｜首周期装满桶：避免上电后前 20 条报警全被限流
IF NOT bInit THEN
    fTok := INT_TO_REAL(nBurst);
    nDrop := 0;
    bInit := TRUE;
END_IF;

// 段 3｜按周期补令牌，上限为桶容量
fTok := fTok + fRatePerMin / 60.0 * fCycleS;
IF fTok > INT_TO_REAL(nBurst) THEN
    fTok := INT_TO_REAL(nBurst);
END_IF;

// 段 4｜准入：有令牌才放行，否则只计数不丢弃
IF bNewAlarm THEN
    IF fTok >= 1.0 THEN
        fTok := fTok - 1.0;
        bPass := TRUE;
    ELSE
        nDrop := nDrop + 1;
    END_IF;
END_IF;

IF fTok < 1.0 THEN
    bThrottled := TRUE;
END_IF;
fTokens := fTok;
nDropped := nDrop;
END_FUNCTION_BLOCK
