(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VibTrendRulDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·旋转机械状态诊断
 * 功能 (Function)       :
 *   振动趋势外推的剩余可用时间：用最近两个采样点的斜率线性外推到报警线，给出 RUL。
 *      线性外推只在"损伤已进入稳定扩展期"时可信，早期损伤呈指数增长，线性外推会
 *      乐观；因此本件同时输出斜率，斜率本身在变陡就说明外推不可用，应交回人工判读。
 *      下降趋势直接给 1e6 h 的哨兵值，不硬编一个负数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10816-3（机器振动烈度）、ISO 13373-1（状态监测）、ISO 281:2007（滚动轴承额定寿命）、ISO 4406（油液颗粒污染度）、SKF 轴承故障频率手册、Randall & Antoni 振动诊断综述（包络与倒谱）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入当前/上次 RMS、采样间隔、报警线、预警提前量；输出斜率、RUL 小时/天与预警
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fRmsNow        : REAL                     ｜ 当前 RMS mm/s
// [IN  ] fRmsPrev       : REAL                     ｜ 上次 RMS mm/s
// [IN  ] fDtH           : REAL                     ｜ 采样间隔 h
// [IN  ] fLimitRms      : REAL                     ｜ 报警线 mm/s
// [IN  ] fWarnH         : REAL                     ｜ 预警提前量 h
// [OUT ] fSlopePerH     : REAL                     ｜ 斜率 (mm/s)/h
// [OUT ] fRulH          : REAL                     ｜ 剩余小时 h
// [OUT ] fRulDays       : REAL                     ｜ 剩余天 d
// [OUT ] bAlarm         : BOOL                     ｜ 进入预警窗
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fGap           : REAL                     ｜ 到报警线余量
// 计算口径 / formula:
//   斜率 = (当前 − 上次)/Δt；RUL = (报警线 − 当前)/斜率；斜率 ≤ 0 时 RUL 取 1e6 h
// 调用示例 / usage:
//   r := FC_DL_VibTrendRulDiag(fRmsNow := 3.2, fRmsPrev := 2.9, fDtH := 168.0,
//                fLimitRms := 4.5, fWarnH := 720.0, fSlopePerH => 0.0018,
//                fRulH => 728.0, fRulDays => 30.3333, bAlarm => FALSE,
//                bOk => TRUE);
//   // 斜率 0.00179 (mm/s)/h，RUL 728 h（30.3 天），距 720 h 预警窗仅差 8 h（临界未触发） → fSlopePerH=0.0018；fRulH=728.0；fRulDays=30.3333；bAlarm=FALSE；bOk=TRUE
// 扫描周期 / scan:  每次采集后调用（采样间隔须稳定，否则斜率失真）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_VibTrendRulDiag : BOOL
VAR_INPUT
    fRmsNow        : REAL                      ;  // 当前 RMS mm/s / Now
    fRmsPrev       : REAL                      ;  // 上次 RMS mm/s / Prev
    fDtH           : REAL                      ;  // 采样间隔 h / Delta hours
    fLimitRms      : REAL                      ;  // 报警线 mm/s / Alarm limit
    fWarnH         : REAL                      ;  // 预警提前量 h / Warn horizon
END_VAR
VAR_OUTPUT
    fSlopePerH     : REAL                      ;  // 斜率 (mm/s)/h / Slope
    fRulH          : REAL                      ;  // 剩余小时 h / RUL hours
    fRulDays       : REAL                      ;  // 剩余天 d / RUL days
    bAlarm         : BOOL                      ;  // 进入预警窗 / Alarm
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fGap           : REAL                      ;  // 到报警线余量 / Gap
END_VAR
VAR CONSTANT
    DL_VB_RUL_SENTINEL        : REAL     := 1.0E6            ;  // 下降趋势哨兵值 h / Sentinel
    DL_VB_RUL_MAX             : REAL     := 1.0E7            ;  // RUL 上限 h / RUL cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_VibTrendRulDiag := FALSE;
fSlopePerH := 0.0; fRulH := 0.0; fRulDays := 0.0; bAlarm := FALSE; bOk := FALSE;

(* 段 1：域闸（报警线必须高于当前值，否则已经越线，不属于外推问题） *)
IF fRmsNow <= 0.0 THEN RETURN; END_IF;
IF fRmsPrev < 0.0 THEN RETURN; END_IF;
IF fDtH <= 0.0 THEN RETURN; END_IF;
IF fLimitRms <= fRmsNow THEN RETURN; END_IF;
IF fWarnH <= 0.0 THEN RETURN; END_IF;

(* 段 2：斜率 *)
fSlopePerH := (fRmsNow - fRmsPrev) / fDtH;

(* 段 3：下降/平趋势给哨兵值 *)
IF fSlopePerH <= 0.0 THEN
    fRulH := DL_VB_RUL_SENTINEL;
    fRulDays := DL_VB_RUL_SENTINEL / 24.0;
    bAlarm := FALSE;
    bOk := TRUE;
    FC_DL_VibTrendRulDiag := FALSE;
    RETURN;
END_IF;

(* 段 4：外推与预警 *)
fGap := fLimitRms - fRmsNow;
fRulH := fGap / fSlopePerH;
IF fRulH > DL_VB_RUL_MAX THEN fRulH := DL_VB_RUL_MAX; END_IF;
fRulDays := fRulH / 24.0;
bAlarm := fRulH < fWarnH;

bOk := TRUE;
FC_DL_VibTrendRulDiag := bAlarm;
END_FUNCTION
