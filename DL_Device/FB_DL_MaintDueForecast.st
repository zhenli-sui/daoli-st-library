(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintDueForecast
 * 类型 (Type)           : FB（维护到期日预测：按实际日均用量外推）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 维护周期通常按「运行小时」定，但停线、淡旺季会让同一台设备
 *                         的日历到期日差出几周。本件用最近日均运行小时把「剩余运行时」
 *                         折算成「剩余日历天」，给出提前预警与超期判定；用量为 0 时
 *                         明确报「不可预测」而不是除零算出一个假日期。
 *                         现场价值：备件与停机窗口要提前约，剩余天数比剩余小时数
 *                         对计划员更有用；而「停机中的设备」不能被判成马上到期。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14224:2016（设备可靠性
 *                         数据与维护策略）与 IEC 60300-3-11（RCM 以运行量为基础的
 *                         维护间隔）关于「用量驱动维护」的原则独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         全部为实数四则运算，无时间库依赖。
 * 接口约定 (Contract)   : rUsePerDay 建议由上层用 7~30 天滑动平均给出；≤0 时
 *                         bNoForecast=TRUE、rRemainDays=-1，调用方不得把 -1 当日数显示。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn           : BOOL ｜ 使能；FALSE 时输出清零
// [IN   ] rRunHours     : REAL ｜ 自上次维护以来累计运行小时
// [IN   ] rUsePerDay    : REAL ｜ 近期日均运行小时（0 = 停机中，不可外推）
// [IN   ] rIntervalHours: REAL ｜ 维护间隔（运行小时），必须 >0
// [IN   ] rWarnDays     : REAL ｜ 提前预警天数
// [OUT  ] rRemainHours  : REAL ｜ 距维护还剩运行小时（已到为 0）
// [OUT  ] rRemainDays   : REAL ｜ 折算剩余日历天（不可预测为 -1）
// [OUT  ] bDueSoon      : BOOL ｜ 剩余天数 ≤ 预警天数
// [OUT  ] bOverdue      : BOOL ｜ 运行小时已达或超过间隔
// [OUT  ] bNoForecast   : BOOL ｜ 无法外推（日均用量≤0 或间隔非法）
// 计算口径 / formula: remain = interval − run；days = remain / usePerDay
// 调用示例 / usage: fbDue(bEn := TRUE, rRunHours := fbRt.rTotalH, rUsePerDay := rAvgUse,
//   rIntervalHours := 2000.0, rWarnDays := 14.0);
//   IF fbDue.bOverdue THEN 立即排产 ELSE IF fbDue.bDueSoon THEN 提前备件 END_IF END_IF
// 扫描周期 / scan:    1 s 级任务即可（本 FB 无积分环节，纯代数计算）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintDueForecast
VAR_INPUT
    bEn            : BOOL;
    rRunHours      : REAL;
    rUsePerDay     : REAL;
    rIntervalHours : REAL;
    rWarnDays      : REAL;
END_VAR
VAR_OUTPUT
    rRemainHours : REAL;
    rRemainDays  : REAL;
    bDueSoon     : BOOL;
    bOverdue     : BOOL;
    bNoForecast  : BOOL;
END_VAR

rRemainHours := 0.0;
rRemainDays := -1.0;
bDueSoon := FALSE;
bOverdue := FALSE;
bNoForecast := FALSE;

IF NOT bEn THEN
    rRemainHours := 0.0;
    rRemainDays := -1.0;
    RETURN;
END_IF;

IF rIntervalHours <= 0.0 THEN
    bNoForecast := TRUE;
    RETURN;
END_IF;

rRemainHours := rIntervalHours - rRunHours;
IF rRemainHours <= 0.0 THEN
    rRemainHours := 0.0;
    bOverdue := TRUE;
END_IF;

IF rUsePerDay <= 0.0 THEN
    bNoForecast := TRUE;                       (* 停机中：不能外推日历日 *)
    RETURN;
END_IF;

rRemainDays := rRemainHours / rUsePerDay;

IF rRemainDays <= rWarnDays THEN
    bDueSoon := TRUE;
END_IF;

END_FUNCTION_BLOCK
