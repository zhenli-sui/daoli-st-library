(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HvacCoolingLoadMeter
 * 类型 (Type)           : FB（冷量计量与能耗积分）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 冷冻水侧冷量计量。Q = ρ · cp · V̇ · (T回 − T供)，即时功率换算成
 *                         kW，再按时间积分成 kWh。用于：分区能耗分摊、机组 COP 计算、
 *                         以及「同样的冷量今年多耗了多少电」这类节能核算。工程细节上
 *                         必须处理三件事：流量为 0 时不做积分（否则噪声累积成假冷量）、
 *                         温差小于 0.2 K 视为无负荷（传感器噪声在零流量附近会来回翻符号）、
 *                         积分按 rDt 折算（不能用固定 1 s 假设）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook—Fundamentals 关于
 *                         水侧冷量计量 Q=ṁ·cp·ΔT 的定义、GB/T 21367 关于冷量表计量的
 *                         要求独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         REAL 积分，长周期建议上层按日转存并清零（rEnergyKwh 可写 0 复位）。
 * 接口约定 (Contract)   : rFlowM3h 为体积流量（m³/h），rSupC/rRetC 为供/回水温度。
 *                         功率 = rho·cp·(flow/3600)·ΔT，单位 kW（因为 kJ/s = kW）。
 *                         积分饱和上限 1e7 kWh，防止长跑数值失真。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn       : BOOL ｜ 使能
// [IN   ] rDt       : REAL ｜ 扫描间隔（秒），积分步长
// [IN   ] rFlowM3h  : REAL ｜ 体积流量（m³/h）
// [IN   ] rSupC     : REAL ｜ 供水温度（℃）
// [IN   ] rRetC     : REAL ｜ 回水温度（℃）
// [IN   ] rCpKjKgK  : REAL ｜ 定压比热（kJ/(kg·K)），水取 4.186
// [IN   ] rRhoKgM3  : REAL ｜ 密度（kg/m³），水取 1000
// [IN   ] bResetEnergy : BOOL ｜ 上升沿清零累计冷量
// [OUT  ] rPowerKw  : REAL ｜ 即时冷量功率（kW）
// [OUT  ] rEnergyKwh: REAL ｜ 累计冷量（kWh）
// [OUT  ] bNoFlow   : BOOL ｜ 流量低于阈值，未积分
// [OUT  ] bLowDt    : BOOL ｜ 温差低于死区，按无负荷处理
// [OUT  ] rDtAct    : REAL ｜ 用于计量的有效温差（K）
// 计算口径 / formula: kW = rho×cp×(flow/3600)×ΔT_eff；kWh += kW×rDt/3600
// 调用示例 / usage: fbLm(bEn := TRUE, rDt := rScanDt, rFlowM3h := rFlow, rSupC := rSup,
//   rRetC := rRet, rCpKjKgK := 4.186, rRhoKgM3 := 1000.0);
//   日报冷量 := fbLm.rEnergyKwh
// 扫描周期 / scan:   每周期调用；1 s 任务即可，积分精度满足计量级 1%
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_HvacCoolingLoadMeter
VAR_INPUT
    bEn          : BOOL;
    rDt          : REAL;
    rFlowM3h     : REAL;
    rSupC        : REAL;
    rRetC        : REAL;
    rCpKjKgK     : REAL;
    rRhoKgM3     : REAL;
    bResetEnergy : BOOL;
END_VAR
VAR_OUTPUT
    rPowerKw   : REAL;
    rEnergyKwh : REAL;
    bNoFlow    : BOOL;
    bLowDt     : BOOL;
    rDtAct     : REAL;
END_VAR
VAR
    bFirst  : BOOL;
    bPrevRst: BOOL;
    rStep   : REAL;
    rCp     : REAL;
    rRho    : REAL;
    rDtf    : REAL;
    rKw     : REAL;
    rFlow   : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    bPrevRst := bResetEnergy;
    rEnergyKwh := 0.0;
    rPowerKw := 0.0;
END_IF;

IF bResetEnergy AND NOT bPrevRst THEN
    rEnergyKwh := 0.0;
END_IF;
bPrevRst := bResetEnergy;

IF NOT bEn THEN
    rPowerKw := 0.0;
    RETURN;
END_IF;

rStep := rDt;
IF rStep <= 0.0 THEN
    rStep := 0.01;
END_IF;
IF rStep > 60.0 THEN
    rStep := 60.0;
END_IF;

rCp := rCpKjKgK;
IF rCp <= 0.0 THEN
    rCp := 4.186;
END_IF;
rRho := rRhoKgM3;
IF rRho <= 0.0 THEN
    rRho := 1000.0;
END_IF;

rFlow := rFlowM3h;
IF rFlow < 0.0 THEN
    rFlow := -rFlow;                           (* 流量计反装时取绝对值，避免负冷量 *)
END_IF;

bNoFlow := rFlow < 0.05;
rDtf := rRetC - rSupC;
bLowDt := (rDtf < 0.2) OR (rDtf > 30.0);       (* 超 30 K 视为传感器故障，不计 *)

rDtAct := 0.0;
IF (NOT bNoFlow) AND (NOT bLowDt) THEN
    rDtAct := rDtf;
END_IF;

(* kJ/s = kW *)
rKw := rRho * rCp * (rFlow / 3600.0) * rDtAct;
IF rKw < 0.0 THEN
    rKw := 0.0;
END_IF;
IF rKw > 100000.0 THEN
    rKw := 100000.0;
END_IF;

rPowerKw := rKw;

IF rKw > 0.0 THEN
    rEnergyKwh := rEnergyKwh + (rKw * rStep / 3600.0);
    IF rEnergyKwh > 10000000.0 THEN
        rEnergyKwh := 10000000.0;
    END_IF;
END_IF;

END_FUNCTION_BLOCK
