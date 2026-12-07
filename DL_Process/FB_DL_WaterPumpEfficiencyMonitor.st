(*==============================================================================
 * 组件名称 (Component)  : FB_DL_WaterPumpEfficiencyMonitor
 * 类型 (Type)           : FB（水力效率在线估算 + 持续低效判定，跨周期保持）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 水泵运行效率在线估算：由流量、扬程、轴功率算出水力效率并给出
 *                         「持续低于阈值」判定。效率由早期 78% 掉到 55% 往往意味着叶轮
 *                         磨损或密封环间隙过大，早两周发现就少一次非计划拆泵。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 3216《回转动力泵 水力性能
 *                         验收试验》对泵效率定义 η = ρgQH/P 的口径、GB 19762《清水离心泵
 *                         能效限定值》对效率等级的划分，以及 IEC 61131-3 第 3 版 TON 语义；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         仅用 LREAL 运算与标准 TON，零厂商方言。
 * 接口约定 (Contract)   : 估算为「水力效率 = 有效功率/轴功率」，已包含泵内损失但不含电机
 *                         与传动损失；若 fPowerKw 取的是电机输入功率，则结果为机组效率，
 *                         阈值须相应下调（本块不猜，由调用方保证取点一致）。停机（流量或
 *                         功率为 0）时不计算、不判定，避免夜间停泵被记成「效率 0%」。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn       : BOOL  ｜ 使能；FALSE 时停止计算与判定
// [IN   ] fFlow     : LREAL ｜ 泵流量 m³/h
// [IN   ] fHead     : LREAL ｜ 泵扬程 m（进出口压差折算或出口压力表折算）
// [IN   ] fPowerKw  : LREAL ｜ 轴功率 kW（或电机输入功率，取点须与阈值一致）
// [IN   ] fEffMin   : LREAL ｜ 效率下限 %，如 55.0
// [IN   ] tLowDelay : TIME  ｜ 持续低效确认时长，如 T#30M（滤掉工况切换瞬态）
// [OUT  ] fHydKw    : LREAL ｜ 有效功率 kW = ρgQH
// [OUT  ] fEffPct   : LREAL ｜ 效率 %；停机时为 -1
// [OUT  ] bLow      : BOOL  ｜ TRUE = 效率持续低于下限（建议安排检修）
// [OUT  ] bRunning  : BOOL  ｜ TRUE = 本次判为运行工况（流量与功率均 >0）
// [OUT  ] bErr      : BOOL  ｜ TRUE = 入参非法（负流量/负扬程/负功率）
// 计算口径 / formula: P_hyd(kW) = 9.81 · Q(m³/h) · H(m) / 3600；
//   η(%) = P_hyd / P_shaft(kW) · 100；η < fEffMin 持续 tLowDelay 判低效
// 调用示例 / usage: fbEff(bEn := TRUE, fFlow := fQ, fHead := fH, fPowerKw := fP,
//   fEffMin := 55.0, tLowDelay := T#30M);
//   IF fbEff.bLow THEN bPumpServiceDue := TRUE; END_IF;
// 扫描周期 / scan:  建议 1~10s 调用一次；tLowDelay 用 TON 累积，须每扫描调用本块
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_WaterPumpEfficiencyMonitor
VAR_INPUT
    bEn       : BOOL;
    fFlow     : LREAL;
    fHead     : LREAL;
    fPowerKw  : LREAL;
    fEffMin   : LREAL;
    tLowDelay : TIME;
END_VAR
VAR_OUTPUT
    fHydKw   : LREAL;
    fEffPct  : LREAL;
    bLow     : BOOL;
    bRunning : BOOL;
    bErr     : BOOL;
END_VAR
VAR
    tonLow : TON;
    fHyd   : LREAL;
    fEff   : LREAL;
END_VAR

fHydKw := 0.0;
fEffPct := -1.0;
bLow := FALSE;
bRunning := FALSE;
bErr := FALSE;

IF NOT bEn THEN
    tonLow(IN := FALSE, PT := tLowDelay);
    RETURN;
END_IF;

IF (fFlow < 0.0) OR (fHead < 0.0) OR (fPowerKw < 0.0) THEN
    bErr := TRUE;
    tonLow(IN := FALSE, PT := tLowDelay);
    RETURN;
END_IF;

(* 停机判据：流量或功率接近 0 时不算效率，避免把停泵记成 0% 效率 *)
IF (fFlow < 0.01) OR (fPowerKw < 0.01) THEN
    bRunning := FALSE;
    fEffPct := -1.0;
    bLow := FALSE;
    tonLow(IN := FALSE, PT := tLowDelay);
    RETURN;
END_IF;

bRunning := TRUE;
fHyd := 9.81 * fFlow * fHead / 3600.0;           (* m³/h × m → kW *)
fHydKw := fHyd;
fEff := (fHyd / fPowerKw) * 100.0;
fEffPct := fEff;

tonLow(IN := (fEff < fEffMin), PT := tLowDelay);
bLow := tonLow.Q;

END_FUNCTION_BLOCK
