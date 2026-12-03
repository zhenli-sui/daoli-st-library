(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HvacChwSupplyTempReset
 * 类型 (Type)           : FB（冷冻水供水温度重置曲线）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 按负荷率重置冷冻水供水温度设定。固定 7 ℃ 供水是「按最不利
 *                         工况设计、按全年运行」的典型浪费：部分负荷时把供水温度提到
 *                         9~10 ℃，冷机蒸发温度随之升高，COP 可提高 5~10%，而末端仍能
 *                         满足。本件给出一条带斜率限幅的重置曲线：负荷越高设定越低，
 *                         并限制每小时的变化量，避免设定跳变引起机组与末端同时振荡。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook—HVAC Systems and
 *                         Equipment 关于冷冻水供水温度重置（CHWST reset）的做法、
 *                         GB 50189 关于冷源侧运行调节的要求独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : 负荷 0% → 设定 rSetMax（高供水温度，省电）；负荷 100% →
 *                         设定 rSetMin。线性插值后按 rRateKPerHour 限速。输出恒在
 *                         [rSetMin, rSetMax] 内，参数倒置自动纠正。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能；FALSE 时输出 rSetMin（保守值）
// [IN   ] rDt          : REAL ｜ 扫描间隔（秒）
// [IN   ] rLoadPct     : REAL ｜ 冷负荷率 0..100
// [IN   ] rSetMin      : REAL ｜ 满负荷供水温度（℃），典型 7.0
// [IN   ] rSetMax      : REAL ｜ 零负荷供水温度（℃），典型 10.0
// [IN   ] rRateKPerHour: REAL ｜ 允许变化率（K/h），典型 0.5
// [OUT  ] rSupplySet   : REAL ｜ 供水温度设定（℃）
// [OUT  ] bAtMin       : BOOL ｜ 已到最低设定
// [OUT  ] bAtMax       : BOOL ｜ 已到最高设定
// [OUT  ] rTarget      : REAL ｜ 曲线目标值（未限速，便于诊断曲线是否合理）
// [OUT  ] bLimiting    : BOOL ｜ 本周期被速率限制
// 计算口径 / formula: target = SetMax − (SetMax−SetMin)×load/100；变化量 ≤ rate×rDt/3600
// 调用示例 / usage: fbRs(bEn := TRUE, rDt := rScanDt, rLoadPct := rLoad, rSetMin := 7.0,
//   rSetMax := 10.0, rRateKPerHour := 0.5); 冷机供水设定 := fbRs.rSupplySet
// 扫描周期 / scan:   每周期调用；建议 1 s 任务（限速按秒折算）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_HvacChwSupplyTempReset
VAR_INPUT
    bEn           : BOOL;
    rDt           : REAL;
    rLoadPct      : REAL;
    rSetMin       : REAL;
    rSetMax       : REAL;
    rRateKPerHour : REAL;
END_VAR
VAR_OUTPUT
    rSupplySet : REAL;
    bAtMin     : BOOL;
    bAtMax     : BOOL;
    rTarget    : REAL;
    bLimiting  : BOOL;
END_VAR
VAR
    bFirst : BOOL;
    rStep  : REAL;
    rLo    : REAL;
    rHi    : REAL;
    rLoad  : REAL;
    rTgt   : REAL;
    rMaxStep : REAL;
    rOut   : REAL;
    rRate  : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    rSupplySet := 7.0;
END_IF;

IF NOT bEn THEN
    rSupplySet := rSetMin;
    rTarget := rSetMin;
    bLimiting := FALSE;
    bAtMin := TRUE;
    bAtMax := FALSE;
    RETURN;
END_IF;

rStep := rDt;
IF rStep <= 0.0 THEN
    rStep := 0.01;
END_IF;
IF rStep > 60.0 THEN
    rStep := 60.0;
END_IF;

(* 参数倒置自动纠正：SetMin 必须是较低的供水温度 *)
rLo := rSetMin;
rHi := rSetMax;
IF rHi < rLo THEN
    rLo := rSetMax;
    rHi := rSetMin;
END_IF;
IF (rHi - rLo) < 0.1 THEN
    rHi := rLo + 0.1;
END_IF;

rLoad := rLoadPct;
IF rLoad < 0.0 THEN
    rLoad := 0.0;
END_IF;
IF rLoad > 100.0 THEN
    rLoad := 100.0;
END_IF;

rTgt := rHi - ((rHi - rLo) * rLoad / 100.0);
rTarget := rTgt;

rRate := rRateKPerHour;
IF rRate <= 0.0 THEN
    rRate := 0.5;
END_IF;

rMaxStep := rRate * rStep / 3600.0;
IF rMaxStep < 0.0001 THEN
    rMaxStep := 0.0001;
END_IF;

bLimiting := FALSE;
rOut := rSupplySet;

IF (rTgt - rSupplySet) > rMaxStep THEN
    rOut := rSupplySet + rMaxStep;
    bLimiting := TRUE;
ELSIF (rSupplySet - rTgt) > rMaxStep THEN
    rOut := rSupplySet - rMaxStep;
    bLimiting := TRUE;
ELSE
    rOut := rTgt;
END_IF;

IF rOut < rLo THEN
    rOut := rLo;
END_IF;
IF rOut > rHi THEN
    rOut := rHi;
END_IF;

rSupplySet := rOut;
bAtMin := rSupplySet <= (rLo + 0.01);
bAtMax := rSupplySet >= (rHi - 0.01);

END_FUNCTION_BLOCK
