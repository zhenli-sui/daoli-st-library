(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HvacChwPumpDiffPressure
 * 类型 (Type)           : FB（冷冻水泵压差设定重置）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 变频泵压差设定值的在线重置。定压差运行的问题是：设计工况下
 *                         压差按最不利环路的满负荷选定，实际大部分时间阀门都关着小半开，
 *                         泵在扬程过剩的状态下运行——多余压差全被阀门节流吃掉。本件看
 *                         「最不利末端阀位」：阀位接近全开说明压差不够（升设定），
 *                         阀位偏小说明压差过剩（降设定），由此把泵频压到刚好够用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook—HVAC Systems and
 *                         Equipment 关于变流量系统压差设定重置（DP reset）与最不利
 *                         环路阀位反馈的做法、GB 50736 关于水泵变频调节的规定独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : rValveMaxPct 应为「最不利末端」阀位（可由上层取全网最大值）。
 *                         阀位 ≥ rUpThrPct 持续则升设定，≤ rDnThrPct 持续则降设定，
 *                         升降均受限幅；输出裁剪在 [rSetMin, rSetMax]。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能
// [IN   ] rDt          : REAL ｜ 扫描间隔（秒）
// [IN   ] rValveMaxPct : REAL ｜ 最不利末端阀位 0..100
// [IN   ] rSetMin      : REAL ｜ 压差设定下限（kPa）
// [IN   ] rSetMax      : REAL ｜ 压差设定上限（kPa）
// [IN   ] rStepKpa     : REAL ｜ 每次调整步长（kPa），典型 2
// [IN   ] rUpThrPct    : REAL ｜ 升压差阀位阈值，典型 90
// [IN   ] rDnThrPct    : REAL ｜ 降压差阀位阈值，典型 60
// [IN   ] rHoldSec     : REAL ｜ 持续判定时间（秒），典型 300
// [OUT  ] rDpSet       : REAL ｜ 压差设定（kPa）
// [OUT  ] bValveStarved: BOOL ｜ 阀位接近全开，压差不足
// [OUT  ] bRaised      : BOOL ｜ 本周期升了设定（脉冲）
// [OUT  ] bLowered     : BOOL ｜ 本周期降了设定（脉冲）
// [OUT  ] bHoldOk      : BOOL ｜ 阀位在合理带内，不调整
// 计算口径 / formula: 阀位 ≥ up 且持续 hold → set+=step；阀位 ≤ dn 且持续 hold → set-=step
// 调用示例 / usage: fbDp(bEn := TRUE, rDt := rScanDt, rValveMaxPct := rWorstValve,
//   rSetMin := 120.0, rSetMax := 220.0, rStepKpa := 2.0);
//   泵变频压差给定 := fbDp.rDpSet
// 扫描周期 / scan:   每周期调用；建议 1 s 任务
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_HvacChwPumpDiffPressure
VAR_INPUT
    bEn          : BOOL;
    rDt          : REAL;
    rValveMaxPct : REAL;
    rSetMin      : REAL;
    rSetMax      : REAL;
    rStepKpa     : REAL;
    rUpThrPct    : REAL;
    rDnThrPct    : REAL;
    rHoldSec     : REAL;
END_VAR
VAR_OUTPUT
    rDpSet        : REAL;
    bValveStarved : BOOL;
    bRaised       : BOOL;
    bLowered      : BOOL;
    bHoldOk       : BOOL;
END_VAR
VAR
    bFirst  : BOOL;
    rStep   : REAL;
    rUpSec  : REAL;
    rDnSec  : REAL;
    rHold   : REAL;
    rLo     : REAL;
    rHi     : REAL;
    rIncr   : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    rDpSet := 160.0;                           (* 初值取典型中压差 *)
    rUpSec := 0.0;
    rDnSec := 0.0;
END_IF;

bRaised := FALSE;
bLowered := FALSE;
bHoldOk := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

rStep := rDt;
IF rStep <= 0.0 THEN
    rStep := 0.01;
END_IF;
IF rStep > 60.0 THEN
    rStep := 60.0;
END_IF;

rLo := rSetMin;
rHi := rSetMax;
IF rHi <= rLo THEN
    rHi := rLo + 1.0;
END_IF;

rHold := rHoldSec;
IF rHold < 1.0 THEN
    rHold := 1.0;
END_IF;

rIncr := rStepKpa;
IF rIncr <= 0.0 THEN
    rIncr := 1.0;
END_IF;

bValveStarved := rValveMaxPct >= 98.0;

IF rValveMaxPct >= rUpThrPct THEN
    rUpSec := rUpSec + rStep;
    rDnSec := 0.0;
ELSIF rValveMaxPct <= rDnThrPct THEN
    rDnSec := rDnSec + rStep;
    rUpSec := 0.0;
ELSE
    rUpSec := 0.0;
    rDnSec := 0.0;
    bHoldOk := TRUE;
END_IF;

IF rUpSec >= rHold THEN
    rDpSet := rDpSet + rIncr;
    rUpSec := 0.0;
    bRaised := TRUE;
ELSIF rDnSec >= rHold THEN
    rDpSet := rDpSet - rIncr;
    rDnSec := 0.0;
    bLowered := TRUE;
END_IF;

IF rDpSet < rLo THEN
    rDpSet := rLo;
END_IF;
IF rDpSet > rHi THEN
    rDpSet := rHi;
END_IF;

END_FUNCTION_BLOCK
