(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HvacChwDeltaTControl
 * 类型 (Type)           : FB（冷冻水温差控制 / 变流量）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 冷冻水系统「小温差综合症」治理。定压差+定流量运行时，末端
 *                         实际只用了 3 K 温差，机组却在 5 K 工况下满负荷——水泵白耗电、
 *                         冷机效率低。本件按「实际温差与目标温差的偏差」调节流量需求：
 *                         温差偏小就减流量（让水在盘管里多待一会），偏大就加流量，
 *                         带死区与速率限幅，避免与压差环互相打架。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook—HVAC Systems and
 *                         Equipment 关于冷冻水变流量与 ΔT 优化的做法、GB 50736 关于
 *                         冷水量调节的规定独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : 输出为流量需求百分比（0..100），供泵变频或比例阀使用。
 *                         死区 = 目标温差 × rDeadbandPct%；偏差在死区内不动。
 *                         变化率受 rRatePctPerSec 限幅，防止流量突变引起机组低压跳。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn           : BOOL ｜ 使能
// [IN   ] rDt           : REAL ｜ 扫描间隔（秒）
// [IN   ] rChwSup       : REAL ｜ 冷冻水供水温度（℃）
// [IN   ] rChwRet       : REAL ｜ 冷冻水回水温度（℃）
// [IN   ] rDtTarget     : REAL ｜ 目标温差（K），典型 5.0
// [IN   ] rDeadbandPct  : REAL ｜ 死区占目标温差的百分比，典型 10
// [IN   ] rGainPerK     : REAL ｜ 每偏离 1 K 的流量修正量（%），典型 15
// [IN   ] rRatePctPerSec: REAL ｜ 输出变化率限幅（%/s），典型 2
// [IN   ] rFlowMin      : REAL ｜ 流量下限（%）
// [IN   ] rFlowMax      : REAL ｜ 流量上限（%）
// [OUT  ] rFlowDemand   : REAL ｜ 流量需求（%）
// [OUT  ] rDtAct        : REAL ｜ 实际温差（K）
// [OUT  ] bLowDt        : BOOL ｜ 温差持续低于目标 70%（小温差征兆）
// [OUT  ] bHighDt       : BOOL ｜ 温差高于目标 130%（流量不足征兆）
// [OUT  ] bDeadband     : BOOL ｜ 偏差处于死区内，本周期未调整
// 计算口径 / formula: ΔT = rChwRet - rChwSup；err = ΔT - rDtTarget；需求修正量 = -err × rGainPerK
// 调用示例 / usage: fbDl(bEn := TRUE, rDt := rScanDt, rChwSup := rSup, rChwRet := rRet,
//   rDtTarget := 5.0, rDeadbandPct := 10.0, rGainPerK := 15.0, rRatePctPerSec := 2.0,
//   rFlowMin := 30.0, rFlowMax := 100.0); 泵频率给定 := fbDl.rFlowDemand
// 扫描周期 / scan:   每周期调用；建议 1 s 任务（温度惯性大，无需更快）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_HvacChwDeltaTControl
VAR_INPUT
    bEn            : BOOL;
    rDt            : REAL;
    rChwSup        : REAL;
    rChwRet        : REAL;
    rDtTarget      : REAL;
    rDeadbandPct   : REAL;
    rGainPerK      : REAL;
    rRatePctPerSec : REAL;
    rFlowMin       : REAL;
    rFlowMax       : REAL;
END_VAR
VAR_OUTPUT
    rFlowDemand : REAL;
    rDtAct      : REAL;
    bLowDt      : BOOL;
    bHighDt     : BOOL;
    bDeadband   : BOOL;
END_VAR
VAR
    bFirst : BOOL;
    rStep  : REAL;
    rTgt   : REAL;
    rDead  : REAL;
    rErr   : REAL;
    rWant  : REAL;
    rMaxStep : REAL;
    rLo    : REAL;
    rHi    : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    rFlowDemand := 60.0;                       (* 初值取中位，避免上电即满频或停泵 *)
END_IF;

IF NOT bEn THEN
    bLowDt := FALSE;
    bHighDt := FALSE;
    RETURN;
END_IF;

rStep := rDt;
IF rStep <= 0.0 THEN
    rStep := 0.01;
END_IF;
IF rStep > 60.0 THEN
    rStep := 60.0;
END_IF;

rTgt := rDtTarget;
IF rTgt <= 0.0 THEN
    rTgt := 5.0;
END_IF;

rLo := rFlowMin;
rHi := rFlowMax;
IF rHi <= rLo THEN
    rHi := rLo + 1.0;
END_IF;

rDtAct := rChwRet - rChwSup;
rErr := rDtAct - rTgt;
rDead := rTgt * rDeadbandPct / 100.0;
IF rDead < 0.1 THEN
    rDead := 0.1;
END_IF;

bLowDt := rDtAct < (rTgt * 0.7);
bHighDt := rDtAct > (rTgt * 1.3);
bDeadband := FALSE;

(* 温差偏小 → 减流量；偏大 → 加流量。注意方向：流量减小可提高温差 *)
rWant := rFlowDemand;
IF (rErr >= -rDead) AND (rErr <= rDead) THEN
    bDeadband := TRUE;
ELSE
    rWant := rFlowDemand - (rErr * rGainPerK);
END_IF;

(* 变化率限幅 *)
rMaxStep := rRatePctPerSec * rStep;
IF rMaxStep < 0.001 THEN
    rMaxStep := 0.001;
END_IF;
IF (rWant - rFlowDemand) > rMaxStep THEN
    rWant := rFlowDemand + rMaxStep;
ELSIF (rFlowDemand - rWant) > rMaxStep THEN
    rWant := rFlowDemand - rMaxStep;
END_IF;

IF rWant < rLo THEN
    rWant := rLo;
END_IF;
IF rWant > rHi THEN
    rWant := rHi;
END_IF;

rFlowDemand := rWant;

END_FUNCTION_BLOCK
