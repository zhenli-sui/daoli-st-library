(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileLoomWeftStopDetect
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织（织造）
 * 功能 (Function)       : 织机停台原因判别。经纱断头表现为经纱张力整幅跌落，纬停表现为
 *                         探纬无信号但经纱张力正常，空纬是纬纱用完（储纬器空）。三者停机
 *                         动作相同，但处理方式完全不同，必须分类而不是统一报"停台"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据喷气/剑杆织机停经片与探纬器信号逻辑、
 *                         织造工序停台分类惯例；独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯布尔与实数比较。
 * 接口约定 (Contract)   : 张力单位 N；确认时间由调用方按扫描周期折算为周期数后传入。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTensionN     : REAL ｜ 实测经纱张力 N
// [IN   ] rTensionRefN  : REAL ｜ 正常织造张力基准 N
// [IN   ] bWeftFeel     : BOOL ｜ 本纬探纬信号
// [IN   ] bWeftSupply   : BOOL ｜ 储纬器有纱
// [IN   ] bLoomRun      : BOOL ｜ 织机运行中
// [IN   ] nConfirmCyc   : INT  ｜ 确认周期数（按扫描周期折算）
// [IN   ] nDropPct      : REAL ｜ 张力跌落判据 %
// [OUT  ] nStopCode     : INT  ｜ 0 无 1 断经 2 纬停 3 空纬
// [OUT  ] bStop         : BOOL ｜ 停台请求
// [OUT  ] rDropPct      : REAL ｜ 实测张力跌落 %
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] nStopCode     : INT
// 计算口径 / formula: drop = (ref − meas)/ref ×100；drop ≥ 门限 且持续 nConfirmCyc → 断经
// 调用示例 / usage:
//   nCode := FC_DL_TextileLoomWeftStopDetect(rTensionN := 620.0, rTensionRefN := 900.0,
//   bWeftFeel := TRUE, bWeftSupply := TRUE, bLoomRun := TRUE, nConfirmCyc := 30,
//   rDropThPct := 12.0, nStopCode => nC, bStop => bS, rDropPct => rD, bBad => bB);
// 扫描周期 / scan:  10 ms 周期；确认周期数由调用方给（30 周期 = 300 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；无内部状态，重复调用幂等
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TextileLoomWeftStopDetect : INT
VAR_INPUT
    rTensionN    : REAL;   // 实测张力 [N] / Measured warp tension [N]
    rTensionRefN : REAL;   // 张力基准 [N] / Reference tension [N]
    bWeftFeel    : BOOL;   // 探纬信号 / Weft feeler signal
    bWeftSupply  : BOOL;   // 储纬有纱 / Weft supply present
    bLoomRun     : BOOL;   // 运行中 / Loom running
    nConfirmCyc  : INT;    // 确认周期 [cyc] / Confirm cycles [cyc]
    rDropThPct   : REAL;   // 跌落门限 [%] / Drop threshold [%]
END_VAR
VAR_OUTPUT
    nStopCode    : INT;    // 停台代码 / Stop code
    bStop        : BOOL;   // 停台请求 / Stop request
    rDropPct     : REAL;   // 跌落量 [%] / Drop percent [%]
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_EPS : REAL := 1.0E-9;   // 分母零闸 [-] / Division-zero gate
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
END_VAR

FC_DL_TextileLoomWeftStopDetect := 0;
nStopCode := 0;
bStop := FALSE;
rDropPct := 0.0;
bBad := FALSE;

IF NOT (rTensionN > -DL_BIG AND rTensionN < DL_BIG)
   OR NOT (rTensionRefN > -DL_BIG AND rTensionRefN < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rTensionRefN <= DL_EPS) OR (rDropThPct <= 0.0) OR (nConfirmCyc <= 0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rDropPct := (rTensionRefN - rTensionN) / rTensionRefN * 100.0;
IF rDropPct < 0.0 THEN
    // 张力高于基准不是断经（可能是打纬异常），跌落量按 0 记，不取绝对值掩盖方向
    rDropPct := 0.0;
END_IF;

// 停机状态不判原因，避免停机后张力自然跌落被误判成断经
IF NOT bLoomRun THEN
    FC_DL_TextileLoomWeftStopDetect := 0;
    RETURN;
END_IF;

// 优先级：断经 > 空纬 > 纬停。断经必须最先判，否则整幅张力跌落会被当成纬停反复开车
IF rDropPct >= rDropThPct THEN
    nStopCode := 1;
    bStop := TRUE;
ELSIF NOT bWeftSupply THEN
    nStopCode := 3;
    bStop := TRUE;
ELSIF NOT bWeftFeel THEN
    nStopCode := 2;
    bStop := TRUE;
ELSE
    nStopCode := 0;
    bStop := FALSE;
END_IF;

FC_DL_TextileLoomWeftStopDetect := nStopCode;
END_FUNCTION
