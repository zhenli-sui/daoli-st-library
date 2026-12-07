(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ParcelInductGapCtrl
 * 类型 (Type)           : FB（节拍间距控制 + 放行判定）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 分拣导入台的包裹间距控制：按皮带线速度与目标间距算「最小放行
 *                         时间间隔」，达到才允许下一件上包。间距太小，两台小车抢同一个
 *                         格口、包裹在交叉带上叠件；间距太大，导入台产能白丢。关键是
 *                         这个间隔必须随线速自动变——线速一提，固定延时就不够用了。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据交叉带分拣机导入段的「按线速折算
 *                         最小间隔（gap = v × t）」控制惯例与 GB/T 18354 分拣作业定义；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；实数与整数
 *                         混合运算，线速为 0 时按最大间隔处理（停机不放行）。
 * 接口约定 (Contract)   : bParcelAtGate=TRUE 表示导入位有件待放；bRelease 为单周期脉冲，
 *                         上层收到后驱动放行机构，并在下一周期把 bParcelAtGate 置 FALSE；
 *                         rBeltSpeed ≤0 时视为停机，bRelease 恒 FALSE 且 bStopped=TRUE。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能
// [IN   ] bParcelAtGate: BOOL ｜ 导入位已就绪（有件待放）
// [IN   ] rBeltSpeed   : REAL ｜ 皮带线速度（m/s）
// [IN   ] nScanMs      : INT ｜ 调用周期（ms）
// [IN   ] rTargetGapM  : REAL ｜ 目标件间距（m，含包裹长度余量）
// [IN   ] rMinGapM     : REAL ｜ 允许最小间距（m，低于此值禁止放行）
// [OUT  ] bRelease     : BOOL ｜ 放行脉冲
// [OUT  ] rGapM        : REAL ｜ 当前已形成的理论间距（m）
// [OUT  ] bTooClose    : BOOL ｜ 间距不足，禁止放行
// [OUT  ] bStopped     : BOOL ｜ 线速为 0（停机）
// [OUT  ] nHoldScans   : DINT ｜ 已保持未放行的周期数（诊断导入堵塞用）
// 调用示例 / usage: fbGap(bEn := TRUE, bParcelAtGate := bAtGate, rBeltSpeed := rSpeed,
//   nScanMs := 20, rTargetGapM := 0.8, rMinGapM := 0.5);
//   IF fbGap.bRelease THEN bGateOpen := TRUE; END_IF
// 扫描周期 / scan:  必须定周期调用（nScanMs 参与间距折算），周期与任务配置一致
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_ParcelInductGapCtrl
VAR_INPUT
    bEn           : BOOL;
    bParcelAtGate : BOOL;
    rBeltSpeed    : REAL;
    nScanMs       : INT;
    rTargetGapM   : REAL;
    rMinGapM      : REAL;
END_VAR
VAR_OUTPUT
    bRelease   : BOOL;
    rGapM      : REAL;
    bTooClose  : BOOL;
    bStopped   : BOOL;
    nHoldScans : DINT;
END_VAR
VAR
    nSinceRel : DINT;
    rSec      : REAL;
    rGap      : REAL;
    rTgt      : REAL;
    rMin      : REAL;
    bFirst    : BOOL;
END_VAR

bRelease := FALSE;
bTooClose := FALSE;
bStopped := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

IF NOT bFirst THEN
    bFirst := TRUE;
    nSinceRel := 0;
END_IF;

IF rBeltSpeed <= 0.0 THEN
    bStopped := TRUE;
    rGapM := 0.0;
    bTooClose := TRUE;
    nHoldScans := nHoldScans + 1;
    RETURN;
END_IF;

rTgt := rTargetGapM;
IF rTgt <= 0.0 THEN
    rTgt := 0.5;
END_IF;
rMin := rMinGapM;
IF rMin < 0.0 THEN
    rMin := 0.0;
END_IF;

(* 已累计时间 × 线速 = 理论间距 *)
IF nScanMs < 1 THEN
    rSec := INT_TO_REAL(DINT_TO_INT(nSinceRel)) / 1000.0;
ELSE
    rSec := INT_TO_REAL(DINT_TO_INT(nSinceRel * INT_TO_DINT(nScanMs))) / 1000.0;
END_IF;
rGap := rSec * rBeltSpeed;
rGapM := rGap;

IF rGap < rMin THEN
    bTooClose := TRUE;
END_IF;

IF bParcelAtGate AND (rGap >= rTgt) AND (rGap >= rMin) THEN
    bRelease := TRUE;
    nSinceRel := 0;                                (* 放行后重新计时 *)
    nHoldScans := 0;
ELSE
    nSinceRel := nSinceRel + 1;
    IF bParcelAtGate THEN
        nHoldScans := nHoldScans + 1;               (* 有件不能放：堵塞征兆 *)
    ELSE
        nHoldScans := 0;
    END_IF;
END_IF;

END_FUNCTION_BLOCK
