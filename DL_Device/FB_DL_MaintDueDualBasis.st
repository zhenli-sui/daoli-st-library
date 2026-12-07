(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintDueDualBasis
 * 类型 (Type)           : FB（双准则比较）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 维保到期双准则判定：运行小时 + 日历天数，任一先到即到期。
 *                         只用运行小时，长期停机的设备（备用泵、消防风机）会永远不到期，
 *                         润滑油和密封件却已自然老化；只用日历天，连续三班满负荷的设备
 *                         会在两次保养之间烧掉轴承。两个准则都必须有，且要能分别显示。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14224 设备维护数据采集与
 *                         IEC 60300-3-11 以可靠性为中心的维修（RCM）中「运行时基与日历时基
 *                         并用」的维护间隔确定方法；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；仅比较与
 *                         百分比折算，除零已保护。
 * 接口约定 (Contract)   : 运行小时与日历天由上层提供（本件不自带 RTC，避免各平台时钟
 *                         差异）；rRunLimit ≤0 或 nCalLimit ≤0 表示该准则停用；
 *                         到期阈值可配提前量（rRunWarnPct 剩余百分比触发预警）。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn         : BOOL ｜ 使能
// [IN   ] rRunHours   : REAL ｜ 自上次保养累计运行小时（上层累加，可为小数）
// [IN   ] nCalDays    : INT ｜ 自上次保养累计日历天数
// [IN   ] rRunLimit   : REAL ｜ 运行小时上限，≤0 表示停用该准则
// [IN   ] nCalLimit   : INT ｜ 日历天上限，≤0 表示停用该准则
// [IN   ] rWarnPct    : REAL ｜ 预警剩余百分比（如 10.0 表示剩 10% 即预警）
// [OUT  ] rRunRemainPct : REAL ｜ 运行小时剩余百分比（0~100，已钳位）
// [OUT  ] nCalRemainDays: INT ｜ 日历剩余天数（可为负 = 已超期）
// [OUT  ] bDueByRun   : BOOL ｜ 运行小时已到期
// [OUT  ] bDueByCal   : BOOL ｜ 日历天已到期
// [OUT  ] bDue        : BOOL ｜ 任一到期
// [OUT  ] bWarn       : BOOL ｜ 未到期但已进入预警区
// [OUT  ] nFirstBasis : INT ｜ 1 运行小时先到 / 2 日历天先到 / 0 均未到
// 调用示例 / usage: fbMt(bEn := TRUE, rRunHours := rPumpHours, nCalDays := nDaysSinceSvc,
//   rRunLimit := 4000.0, nCalLimit := 180, rWarnPct := 10.0);
//   IF fbMt.bDue THEN bMaintReq := TRUE; END_IF
// 扫描周期 / scan:  每周期或每分钟调用均可（输入是累计量，结果与调用频率无关）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintDueDualBasis
VAR_INPUT
    bEn       : BOOL;
    rRunHours : REAL;
    nCalDays  : INT;
    rRunLimit : REAL;
    nCalLimit : INT;
    rWarnPct  : REAL;
END_VAR
VAR_OUTPUT
    rRunRemainPct  : REAL;
    nCalRemainDays : INT;
    bDueByRun      : BOOL;
    bDueByCal      : BOOL;
    bDue           : BOOL;
    bWarn          : BOOL;
    nFirstBasis    : INT;
END_VAR
VAR
    rPct  : REAL;
    bRunUsed : BOOL;
    bCalUsed : BOOL;
END_VAR

rRunRemainPct := 100.0;
nCalRemainDays := 0;
bDueByRun := FALSE;
bDueByCal := FALSE;
bDue := FALSE;
bWarn := FALSE;
nFirstBasis := 0;

IF NOT bEn THEN
    RETURN;
END_IF;

bRunUsed := rRunLimit > 0.0;
bCalUsed := nCalLimit > 0;

IF bRunUsed THEN
    rPct := (rRunLimit - rRunHours) / rRunLimit * 100.0;
    IF rPct < 0.0 THEN
        rPct := 0.0;
    END_IF;
    IF rPct > 100.0 THEN
        rPct := 100.0;
    END_IF;
    rRunRemainPct := rPct;
    bDueByRun := rRunHours >= rRunLimit;
END_IF;

IF bCalUsed THEN
    nCalRemainDays := nCalLimit - nCalDays;
    bDueByCal := nCalDays >= nCalLimit;
END_IF;

bDue := bDueByRun OR bDueByCal;

(* 先到准则判定：谁的剩余比例更小 *)
IF bDue THEN
    IF bDueByRun AND bDueByCal THEN
        nFirstBasis := 1;                          (* 两者同时到期，按运行小时归因 *)
    ELSIF bDueByRun THEN
        nFirstBasis := 1;
    ELSE
        nFirstBasis := 2;
    END_IF;
ELSE
    bWarn := FALSE;
    IF bRunUsed AND (rRunRemainPct <= rWarnPct) THEN
        bWarn := TRUE;
    END_IF;
    IF bCalUsed AND (rWarnPct > 0.0) THEN
        IF INT_TO_REAL(nCalRemainDays) <= (INT_TO_REAL(nCalLimit) * rWarnPct / 100.0) THEN
            bWarn := TRUE;
        END_IF;
    END_IF;
END_IF;

END_FUNCTION_BLOCK
