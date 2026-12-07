(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TireExtrusionDieSwell
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·轮胎（挤出膨胀）
 * 功能 (Function)       : 胎面/胎侧挤出机口型膨胀率与牵引比核算。胶料出模后弹性回复
 *                         使截面尺寸大于口型，膨胀率 = (出模尺寸−口型尺寸)/口型尺寸；
 *                         牵引比 = 牵引线速/出模线速。两者共同决定成品截面：膨胀大而
 *                         牵引快会薄壁，膨胀小而牵引慢会积料焦烧。故双量联合分级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《橡胶工业手册》第六分册挤出章
 *                         口型膨胀率与牵引比定义；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 尺寸 mm，线速 m/min；膨胀率与牵引比均为无因次百分数。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rDieMm        : REAL ｜ 口型开度 mm
// [IN   ] rEmergMm      : REAL ｜ 出模实测尺寸 mm（冷却前、离模 50 mm 内）
// [IN   ] rDieSpeedMpm  : REAL ｜ 出模线速 m/min
// [IN   ] rTakeMpm      : REAL ｜ 牵引线速 m/min
// [IN   ] rTargetSwellPct : REAL ｜ 目标膨胀率 %
// [IN   ] rSwellTolPct  : REAL ｜ 膨胀率允差 %
// [OUT  ] rSwellPct     : REAL ｜ 膨胀率 %
// [OUT  ] rDrawRatio    : REAL ｜ 牵引比 [-]
// [OUT  ] rAreaRatio    : REAL ｜ 截面积比 [-]
// [OUT  ] nLevel        : INT  ｜ 0 正常 1 预警 2 超限
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 膨胀率       : REAL ｜ %，非法时返回 -1.0
// 计算口径 / formula: 膨胀= (出模−口型)/口型·100；牵引比=牵引线速/出模线速；
//                     截面积比=膨胀比²（同向等比假设）
// 调用示例 / usage:
//   rS := FC_DL_TireExtrusionDieSwell(rDieMm := 18.0, rEmergMm := 22.6,
//           rDieSpeedMpm := 4.2, rTakeMpm := 4.6, rTargetSwellPct := 25.0,
//           rSwellTolPct := 5.0, rSwellPct => rS, rDrawRatio => rDr,
//           rAreaRatio => rAr, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  500 ms 周期（激光测径仪刷新）
// 运行环境 / env:   IEC 61131-3 标准 ST；膨胀率假定截面同向等比，异形口型须按向分解
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TireExtrusionDieSwell : REAL
VAR_INPUT
    rDieMm         : REAL;   // 口型开度 [mm] / Die opening [mm]
    rEmergMm       : REAL;   // 出模尺寸 [mm] / Emerged size [mm]
    rDieSpeedMpm   : REAL;   // 出模线速 [m/min] / Die exit speed [m/min]
    rTakeMpm       : REAL;   // 牵引线速 [m/min] / Take-up speed [m/min]
    rTargetSwellPct: REAL;   // 目标膨胀 [%] / Target swell [%]
    rSwellTolPct   : REAL;   // 膨胀允差 [%] / Swell tolerance [%]
END_VAR
VAR_OUTPUT
    rSwellPct      : REAL;   // 膨胀率 [%] / Die swell [%]
    rDrawRatio     : REAL;   // 牵引比 [-] / Draw-down ratio [-]
    rAreaRatio     : REAL;   // 面积比 [-] / Area ratio [-]
    nLevel         : INT;    // 等级 / Level
    bBad           : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rSwellRatio    : REAL;   // 膨胀比 [-] / Swell ratio [-]
    rAbsDev        : REAL;   // 偏差绝对值 [%] / Absolute deviation [%]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_TireExtrusionDieSwell := -1.0;
rSwellPct := 0.0;
rDrawRatio := 0.0;
rAreaRatio := 0.0;
nLevel := 0;
bBad := FALSE;
rSwellRatio := 0.0;
rAbsDev := 0.0;

// 段 2｜非有限拦截
IF NOT (rDieMm > -DL_BIG AND rDieMm < DL_BIG)
   OR NOT (rEmergMm > -DL_BIG AND rEmergMm < DL_BIG)
   OR NOT (rDieSpeedMpm > -DL_BIG AND rDieSpeedMpm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rTakeMpm > -DL_BIG AND rTakeMpm < DL_BIG)
   OR NOT (rTargetSwellPct > -DL_BIG AND rTargetSwellPct < DL_BIG)
   OR NOT (rSwellTolPct > -DL_BIG AND rSwellTolPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：口型与出模尺寸为正，出模速度为正，允差非负
IF rDieMm <= DL_EPS OR rEmergMm <= DL_EPS OR rDieSpeedMpm <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rTakeMpm <= 0.0 OR rSwellTolPct < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜膨胀率与牵引比
rSwellRatio := rEmergMm / rDieMm;
rSwellPct := (rSwellRatio - 1.0) * 100.0;
rDrawRatio := rTakeMpm / rDieSpeedMpm;

// 段 5｜面积比：同向等比膨胀时面积按平方增长
rAreaRatio := rSwellRatio * rSwellRatio;
IF NOT (rAreaRatio > -DL_BIG AND rAreaRatio < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 6｜分级：膨胀率偏离目标绝对百分点，超允差预警、超两倍允差超限
rAbsDev := rSwellPct - rTargetSwellPct;
IF rAbsDev < 0.0 THEN
    rAbsDev := -rAbsDev;
END_IF;
IF rAbsDev >= 2.0 * rSwellTolPct THEN
    nLevel := 2;
ELSIF rAbsDev >= rSwellTolPct THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_TireExtrusionDieSwell := rSwellPct;
END_FUNCTION
