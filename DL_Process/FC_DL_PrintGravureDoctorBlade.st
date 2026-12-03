(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintGravureDoctorBlade
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·印刷（凹印刮刀）
 * 功能 (Function)       : 凹印刮刀压力与刀线风险评估。刮刀压力过低会刮不净网穴外余墨，
 *                         在印品上形成沿走纸方向的"刀线"；压力过高则加速版辊与刮刀磨损。
 *                         压力需求随车速上升（墨膜动压增大），因此判据是"压力/车速"的
 *                         归一化比值，而不是绝对压力。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据凹印刮刀压力 1.5~3.0 bar、
 *                         刀线成因（余墨未刮净）与版辊磨损经验；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用实数运算。
 * 接口约定 (Contract)   : 压力 bar；角度度；车速 m/min；输出建议压力与风险等级。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rPressBar    : REAL ｜ 当前刮刀压力 bar
// [IN   ] rAngleDeg    : REAL ｜ 刮刀角度 度
// [IN   ] rSpeedMpm    : REAL ｜ 车速 m/min
// [IN   ] rRefSpeedMpm : REAL ｜ 基准车速 m/min
// [IN   ] rBasePressBar: REAL ｜ 基准车速下所需压力 bar
// [IN   ] rWearHours   : REAL ｜ 刮刀已用时长 h
// [OUT  ] rNeedPressBar: REAL ｜ 当前车速所需压力 bar
// [OUT  ] rRatio       : REAL ｜ 实际/需求 压力比
// [OUT  ] nRisk        : INT  ｜ 0 正常 1 偏低(刀线风险) 2 偏高(磨损) 3 超期
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 风险等级     : INT
// 计算口径 / formula: need = base·(1+0.35·(v/vref−1))；ratio = press/need；角度 45~70° 为常规
// 调用示例 / usage:
//   nR := FC_DL_PrintGravureDoctorBlade(rPressBar := 2.2, rAngleDeg := 60.0,
//   rSpeedMpm := 150.0, rRefSpeedMpm := 120.0, rBasePressBar := 1.8,
//   rWearHours := 320.0, rNeedPressBar => rN, rRatio => rR, nRisk => nR, bBad => bB);
// 扫描周期 / scan:  1 s 周期；纯代数
// 运行环境 / env:   IEC 61131-3 标准 ST；比值下限已钳，防需求压力趋零时比值爆表
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PrintGravureDoctorBlade : INT
VAR_INPUT
    rPressBar     : REAL;   // 刮刀压力 [bar] / Blade pressure [bar]
    rAngleDeg     : REAL;   // 刮刀角度 [deg] / Blade angle [deg]
    rSpeedMpm     : REAL;   // 车速 [m/min] / Line speed [m/min]
    rRefSpeedMpm  : REAL;   // 基准车速 [m/min] / Reference speed [m/min]
    rBasePressBar : REAL;   // 基准压力 [bar] / Base pressure [bar]
    rWearHours    : REAL;   // 已用时长 [h] / Used hours [h]
END_VAR
VAR_OUTPUT
    rNeedPressBar : REAL;   // 需求压力 [bar] / Required pressure [bar]
    rRatio        : REAL;   // 压力比 [-] / Pressure ratio [-]
    nRisk         : INT;    // 风险等级 / Risk level
    bBad          : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_EPS : REAL := 1.0E-9;    // 分母零闸 [-] / Division-zero gate
    DL_BIG : REAL := 1.0E12;    // 非有限值闸 [-] / Finiteness gate
    DL_K   : REAL := 0.35;      // 车速敏感系数 [-] / Speed sensitivity
    DL_WEAR_LIMIT : REAL := 500.0;  // 刮刀寿命 [h] / Blade life [h]
    DL_ANG_MIN : REAL := 40.0;  // 角度下限 [deg] / Angle lower bound
    DL_ANG_MAX : REAL := 75.0;  // 角度上限 [deg] / Angle upper bound
END_VAR

FC_DL_PrintGravureDoctorBlade := 0;
rNeedPressBar := 0.0;
rRatio := 0.0;
nRisk := 0;
bBad := FALSE;

IF NOT (rPressBar > -DL_BIG AND rPressBar < DL_BIG)
   OR NOT (rAngleDeg > -DL_BIG AND rAngleDeg < DL_BIG)
   OR NOT (rSpeedMpm > -DL_BIG AND rSpeedMpm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rPressBar < 0.0) OR (rSpeedMpm <= DL_EPS) OR (rRefSpeedMpm <= DL_EPS)
   OR (rBasePressBar <= 0.0) OR (rWearHours < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
// 角度越出常规区间属装夹错，压力判据失效
IF (rAngleDeg < DL_ANG_MIN) OR (rAngleDeg > DL_ANG_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rNeedPressBar := rBasePressBar * (1.0 + DL_K * (rSpeedMpm / rRefSpeedMpm - 1.0));
IF rNeedPressBar <= DL_EPS THEN
    rNeedPressBar := DL_EPS;
END_IF;

rRatio := rPressBar / rNeedPressBar;

// 超期优先：刮刀到寿命后即使压力正常也会因刃口磨损出刀线
IF rWearHours >= DL_WEAR_LIMIT THEN
    nRisk := 3;
ELSIF rRatio < 0.90 THEN
    nRisk := 1;         // 压力不足，余墨刮不净
ELSIF rRatio > 1.25 THEN
    nRisk := 2;         // 压力过高，加速磨损
ELSE
    nRisk := 0;
END_IF;

FC_DL_PrintGravureDoctorBlade := nRisk;
END_FUNCTION
