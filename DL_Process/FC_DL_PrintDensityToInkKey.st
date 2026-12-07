(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintDensityToInkKey
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·印刷（墨量闭环）
 * 功能 (Function)       : 密度偏差到墨键开度的比例控制量。墨键开度与密度不是线性关系，
 *                         但在工作点附近可线性化，用增益 K 做增量式调节；必须带死区，
 *                         否则密度测量噪声（±0.02）会让墨键持续抖动、反而造成墨色不匀。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据胶印墨键增量式密度闭环惯例
 *                         （死区 0.02 密度、增益 20~40 %/密度单位）；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用实数运算。
 * 接口约定 (Contract)   : 输入当前开度与目标/实测密度，输出新开度 0~100%，无积分项。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rKeyPct      : REAL ｜ 当前墨键开度 %
// [IN   ] rTargetDens  : REAL ｜ 目标密度
// [IN   ] rMeasDens    : REAL ｜ 实测密度
// [IN   ] rGainPctPerD : REAL ｜ 增益 %/密度单位
// [IN   ] rDeadband    : REAL ｜ 死区 密度单位
// [IN   ] rMaxStepPct  : REAL ｜ 单次最大调节量 %
// [OUT  ] rNewKeyPct   : REAL ｜ 新开度 %
// [OUT  ] rStepPct     : REAL ｜ 本次调节量 %
// [OUT  ] bInBand      : BOOL ｜ 在死区内（不调节）
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 新开度 %     : REAL
// 计算口径 / formula: step = K·(target−meas)，|err|≤deadband 时 step=0；step 钳 ±maxStep
// 调用示例 / usage:
//   rK := FC_DL_PrintDensityToInkKey(rKeyPct := 45.0, rTargetDens := 1.45,
//   rMeasDens := 1.38, rGainPctPerD := 30.0, rDeadband := 0.02, rMaxStepPct := 8.0,
//   rNewKeyPct => rN, rStepPct => rS, bInBand => bI, bBad => bB);
// 扫描周期 / scan:  500 ms 周期；增量式，调用频率决定收敛速度
// 运行环境 / env:   IEC 61131-3 标准 ST；输出钳 0~100% 并限单步，防墨键过冲
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PrintDensityToInkKey : REAL
VAR_INPUT
    rKeyPct      : REAL;   // 当前开度 [%] / Current key opening [%]
    rTargetDens  : REAL;   // 目标密度 [-] / Target density [-]
    rMeasDens    : REAL;   // 实测密度 [-] / Measured density [-]
    rGainPctPerD : REAL;   // 增益 [%/dens] / Gain [%/dens]
    rDeadband    : REAL;   // 死区 [dens] / Deadband [dens]
    rMaxStepPct  : REAL;   // 单步上限 [%] / Max step [%]
END_VAR
VAR_OUTPUT
    rNewKeyPct   : REAL;   // 新开度 [%] / New key opening [%]
    rStepPct     : REAL;   // 调节量 [%] / Adjustment [%]
    bInBand      : BOOL;   // 死区内 / In deadband
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rErr  : REAL;          // 密度偏差 [dens] / Density error [dens]
    rAbs  : REAL;          // 偏差绝对值 [dens] / Absolute error [dens]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
END_VAR

FC_DL_PrintDensityToInkKey := 0.0;
rNewKeyPct := 0.0;
rStepPct := 0.0;
bInBand := FALSE;
bBad := FALSE;

IF NOT (rKeyPct > -DL_BIG AND rKeyPct < DL_BIG)
   OR NOT (rTargetDens > -DL_BIG AND rTargetDens < DL_BIG)
   OR NOT (rMeasDens > -DL_BIG AND rMeasDens < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rKeyPct < 0.0) OR (rKeyPct > 100.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rGainPctPerD <= 0.0) OR (rDeadband < 0.0) OR (rMaxStepPct <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rErr := rTargetDens - rMeasDens;
rAbs := rErr;
IF rAbs < 0.0 THEN
    rAbs := -rAbs;
END_IF;

IF rAbs <= rDeadband THEN
    // 死区内不动：密度计噪声 0.02 级别，强行调节只会让墨键来回抖
    bInBand := TRUE;
    rStepPct := 0.0;
ELSE
    // 死区外扣除死区宽度，避免跨越死区边界时阶跃
    IF rErr > 0.0 THEN
        rErr := rErr - rDeadband;
    ELSE
        rErr := rErr + rDeadband;
    END_IF;
    rStepPct := rGainPctPerD * rErr;
    IF rStepPct > rMaxStepPct THEN
        rStepPct := rMaxStepPct;
    ELSIF rStepPct < (0.0 - rMaxStepPct) THEN
        rStepPct := 0.0 - rMaxStepPct;
    END_IF;
END_IF;

rNewKeyPct := rKeyPct + rStepPct;
IF rNewKeyPct < 0.0 THEN
    rNewKeyPct := 0.0;
ELSIF rNewKeyPct > 100.0 THEN
    rNewKeyPct := 100.0;
END_IF;

// 输出实际生效的调节量（钳位后回算），不是理论调节量
rStepPct := rNewKeyPct - rKeyPct;

FC_DL_PrintDensityToInkKey := rNewKeyPct;
END_FUNCTION
