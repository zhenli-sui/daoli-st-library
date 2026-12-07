(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmOperatorLoad
 * 类型 (Type)           : FB（操作员处理负荷评估）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 用「积压待确认报警 ÷ 单位时间可处理能力」估算操作员负荷。
 *                         报警治理里最常被忽略的一条：系统一小时报 200 条、人只能处理
 *                         60 条，则无论每条多正确，都有 140 条注定被盲确认——这就是
 *                         报警系统失效的真实机理。本件输出负荷率并在持续超载时建议
 *                         降级（提高门槛/启用延时确认），把「人跟不上」变成可测量指标。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 §11 操作员响应与
 *                         报警负荷（alarm load）评估要求、ISA-18.2 关于每 10 分钟
 *                         可处理报警数的工程准则独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : nNewAlarms 为本次调用区间内新增的待确认报警数（调用方累加）。
 *                         队列按 rCapacityPerMin 连续泄放；负荷率 = 队列 ÷ 一分钟处理量。
 *                         超载需持续 rHoldSec 秒才置 bDegrade，避免瞬时峰值误动作。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn             : BOOL ｜ 使能
// [IN   ] rDt             : REAL ｜ 扫描间隔（秒）
// [IN   ] nNewAlarms      : INT ｜ 本次区间新增待确认报警数
// [IN   ] nAcked          : INT ｜ 本次区间已确认数（人工处理回执）
// [IN   ] rCapacityPerMin : REAL ｜ 操作员每分钟可处理条数（工程标定值，建议 6~12）
// [IN   ] rHoldSec        : REAL ｜ 超载持续判定时间（秒）
// [OUT  ] rLoadPct        : REAL ｜ 负荷率百分比（100 = 恰好一分钟工作量）
// [OUT  ] nQueue          : INT ｜ 当前积压条数
// [OUT  ] bOverloaded     : BOOL ｜ 负荷率超过 100%
// [OUT  ] bDegrade        : BOOL ｜ 持续超载，建议降级报警配置
// [OUT  ] rOverSec        : REAL ｜ 已连续超载时长
// 计算口径 / formula: 泄放量 = rCapacityPerMin × rDt / 60；负荷率 = nQueue / rCapacityPerMin × 100
// 调用示例 / usage: fbLd(bEn := TRUE, rDt := rScanDt, nNewAlarms := nNewCnt,
//   nAcked := nAckCnt, rCapacityPerMin := 8.0, rHoldSec := 300.0);
//   IF fbLd.bDegrade THEN 提示「报警负荷持续超载，建议提高门槛」END_IF
// 扫描周期 / scan:   每周期调用；建议置于 100 ms~1 s 任务
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmOperatorLoad
VAR_INPUT
    bEn             : BOOL;
    rDt             : REAL;
    nNewAlarms      : INT;
    nAcked          : INT;
    rCapacityPerMin : REAL;
    rHoldSec        : REAL;
END_VAR
VAR_OUTPUT
    rLoadPct    : REAL;
    nQueue      : INT;
    bOverloaded : BOOL;
    bDegrade    : BOOL;
    rOverSec    : REAL;
END_VAR
VAR
    bFirst : BOOL;
    rQ     : REAL;
    rStep  : REAL;
    rCap   : REAL;
    rOut   : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    rQ := 0.0;
    rOverSec := 0.0;
    rLoadPct := 0.0;
    bOverloaded := FALSE;
    bDegrade := FALSE;
END_IF;

IF NOT bEn THEN
    bOverloaded := FALSE;
    bDegrade := FALSE;
    rOverSec := 0.0;
    RETURN;
END_IF;

rStep := rDt;
IF rStep <= 0.0 THEN
    rStep := 0.01;
END_IF;
IF rStep > 60.0 THEN
    rStep := 60.0;
END_IF;

rCap := rCapacityPerMin;
IF rCap < 0.1 THEN
    rCap := 0.1;                               (* 防止除零；标定失真时负荷率会极高，属于有意行为 *)
END_IF;

(* 入队与人工确认 *)
IF nNewAlarms > 0 THEN
    rQ := rQ + DINT_TO_REAL(INT_TO_DINT(nNewAlarms));
END_IF;
IF nAcked > 0 THEN
    rQ := rQ - DINT_TO_REAL(INT_TO_DINT(nAcked));
END_IF;

(* 按处理能力自然泄放（即使没人确认，也会有过期/隔离的处理通道） *)
rOut := rCap * rStep / 60.0;
rQ := rQ - rOut;

IF rQ < 0.0 THEN
    rQ := 0.0;
END_IF;
IF rQ > 10000.0 THEN
    rQ := 10000.0;                             (* 饱和，避免 REAL 累积失真 *)
END_IF;

rLoadPct := (rQ / rCap) * 100.0;
nQueue := REAL_TO_INT(rQ);

IF rLoadPct > 100.0 THEN
    bOverloaded := TRUE;
    rOverSec := rOverSec + rStep;
    IF rOverSec >= rHoldSec THEN
        bDegrade := TRUE;
    END_IF;
ELSE
    bOverloaded := FALSE;
    rOverSec := 0.0;
    bDegrade := FALSE;                         (* 负荷回落即撤销建议 *)
END_IF;

END_FUNCTION_BLOCK
