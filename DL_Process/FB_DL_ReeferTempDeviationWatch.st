(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ReeferTempDeviationWatch
 * 类型 (Type)           : FB（港口：冷藏箱温度偏差监视与断电/传感器区分）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头
 * 功能 (Function)       : 冷藏箱（reefer）在堆场插电待装，货值高、容错低。现场
 *                         最怕三种情况混为一谈：① 箱内温度真的偏离设定（制冷故障
 *                         或频繁开门）；② 电源插座断电（温度传感器还在读数，只是
 *                         慢慢飘）；③ 传感器自身坏（读数超出物理可能范围）。三者的
 *                         处置完全不同：第一种要派人上箱检查，第二种要换插座，第三种
 *                         是仪表问题不该报警叫人。本件按"电源状态 + 读数合理性 +
 *                         偏差持续"三层判据区分四态，并对偏差做持续确认以滤掉除霜
 *                         期间的正常回温尖峰。
 *                         现场价值：一个报警对应一个正确动作，不再"报了就派人"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据冷藏集装箱温控与堆场
 *                         reefer 监控惯例（设定/回风/送风三点判读、除霜期豁免）
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : nState：0 正常 1 温度偏差 2 断电 3 传感器异常。
 *                         送风温度合理区间取 −40~+60℃，超界直接判传感器异常
 *                         （冷藏箱不会到 60℃ 以上，出现即为仪表/接线问题）。
 *                         tDevDelay 建议 300~600s，以跨过除霜回温。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSetpoint   : REAL ｜ 设定温度（℃）
// [IN   ] rSupply     : REAL ｜ 送风温度（℃）
// [IN   ] rReturn     : REAL ｜ 回风温度（℃）
// [IN   ] bPowerOk    : BOOL ｜ 插座供电正常
// [IN   ] rDevLimit   : REAL ｜ 允许偏差（K），建议 2.0
// [IN   ] tDevDelay   : TIME ｜ 偏差持续确认时间，建议 T#5M
// [OUT  ] nState      : INT  ｜ 0 正常 1 温度偏差 2 断电 3 传感器异常
// [OUT  ] rDevSupply  : REAL ｜ 送风偏差（K）
// [OUT  ] rDevReturn  : REAL ｜ 回风偏差（K）
// [OUT  ] bWarn       : BOOL ｜ 需要人工介入（1/2 态）
// [OUT  ] bValid      : BOOL ｜ 参数合法
// 调用示例 / usage: fbRf(rSetpoint := -18.0, rSupply := -16.5, rReturn := -17.2,
//     bPowerOk := bPlug, rDevLimit := 2.0, tDevDelay := T#5M);
//   CASE fbRf.nState OF
//     1: 派工上箱检查制冷机组;
//     2: 派电工查插座与电缆;
//     3: 报仪表班校线，不派人上箱;
//   END_CASE
// 扫描周期 / scan:   有状态（TON 持续确认）；每周期调用，周期 1~5s 即可
// 运行环境 / env:   IEC 61131-3 标准 ST；TON 为标准功能块，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_ReeferTempDeviationWatch
VAR_INPUT
    rSetpoint : REAL;
    rSupply   : REAL;
    rReturn   : REAL;
    bPowerOk  : BOOL;
    rDevLimit : REAL;
    tDevDelay : TIME;
END_VAR
VAR_OUTPUT
    nState    : INT;
    rDevSupply: REAL;
    rDevReturn: REAL;
    bWarn     : BOOL;
    bValid    : BOOL;
END_VAR
VAR
    tmDev : TON;
    bDev  : BOOL;
END_VAR

bValid := (rDevLimit > 0.0) AND (tDevDelay > T#0S);
nState := 3;
bWarn := FALSE;
rDevSupply := 0.0;
rDevReturn := 0.0;

IF NOT bValid THEN
    tmDev(IN := FALSE, PT := tDevDelay);
    RETURN;
END_IF

(* 1) 传感器合理性优先：读数超出冷藏箱物理区间 → 仪表问题，不占用人工 *)
IF (rSupply < -40.0) OR (rSupply > 60.0) OR (rReturn < -40.0) OR (rReturn > 60.0) THEN
    nState := 3;
    bWarn := FALSE;
    tmDev(IN := FALSE, PT := tDevDelay);
    RETURN;
END_IF

rDevSupply := rSupply - rSetpoint;
rDevReturn := rReturn - rSetpoint;

(* 2) 断电：优先报断电（此时温度偏差是后果，不是原因） *)
IF NOT bPowerOk THEN
    nState := 2;
    bWarn := TRUE;
    tmDev(IN := FALSE, PT := tDevDelay);
    RETURN;
END_IF

(* 3) 温度偏差：送风或回风任一路超限即进入确认计时 *)
bDev := (ABS(rDevSupply) > rDevLimit) OR (ABS(rDevReturn) > rDevLimit);
tmDev(IN := bDev, PT := tDevDelay);

IF tmDev.Q THEN
    nState := 1;
    bWarn := TRUE;
ELSE
    nState := 0;
    bWarn := FALSE;
END_IF

END_FUNCTION_BLOCK
