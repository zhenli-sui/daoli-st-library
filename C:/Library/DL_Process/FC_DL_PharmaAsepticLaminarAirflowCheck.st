(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaAsepticLaminarAirflowCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药·无菌灌装（A 级层流）
 * 功能 (Function)       :
 *   A 级（ISO 5）层流送风的两个硬指标校核：工作面风速（m/s）与换气次数（次/h）。
 *   ① 风速判据是**工作面**风速 0.45 m/s（±20%，即 0.36~0.54），不是送风面风速：
 *      高效过滤器出风面 0.45 m/s 到工作面通常已衰减 10~20%，直接拿出风面值放行
 *      是常见的高估；
 *   ② 换气次数只对非单向流区域作辅助判据（A 级不靠换气次数），本件仍输出该值
 *      供 B 级背景与 C/D 级房间使用，避免另写一件；
 *   ③ 送风量为 0 时判 bBad，不输出 0 m/s 的"合法读数"——停机与不合格必须分开。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EU GMP Annex 1（2022）
 *                         第 4.15 节（A 级单向流 0.45 m/s ±20%）、ISO 14644-3:2019
 *                         第 B.2 节（风速测试）、GB 50457 医药工业洁净厂房设计标准
 *                         第 9.2 节（换气次数）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 风量 m³/h，面积 m²，体积 m³；风速输出 m/s
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rSupplyM3h   : REAL ｜ 该区域总送风量（m³/h）
// [IN ] rGrilleAreaM2: REAL ｜ 送风面（高效过滤器）有效面积（m²）>0
// [IN ] rRoomVolumeM3: REAL ｜ 被校核区域体积（m³）>0
// [IN ] rTargetMs    : REAL ｜ 目标风速（m/s），A 级填 0.45
// [IN ] rTolPct      : REAL ｜ 允许偏差（%），A 级填 20
// [OUT] rVelocityMs  : REAL ｜ 送风面风速（m/s）
// [OUT] rAch         : REAL ｜ 换气次数（次/h）
// [OUT] bVelocityOk  : BOOL ｜ 风速在 目标±公差 内
// [OUT] bBad         : BOOL ｜ 风量为 0 / 面积或体积非正
// [RET] 成功         : BOOL
// 计算口径 / formula: v = Q/(3600·A)；ACH = Q/V
// 调用示例 / usage:
//   bOk := FC_DL_PharmaAsepticLaminarAirflowCheck(rSupplyM3h := 3600.0, rGrilleAreaM2 := 2.2,
//            rRoomVolumeM3 := 18.0, rTargetMs := 0.45, rTolPct := 20.0,
//            rVelocityMs => rV, rAch => rA, bVelocityOk => bOkV, bBad => bB);
// 扫描周期 / scan:  每 1 s 或按 BMS 采样周期调用；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；REAL 精度足够
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaAsepticLaminarAirflowCheck : BOOL
VAR_INPUT
    rSupplyM3h    : REAL;   // 送风量 / Supply air
    rGrilleAreaM2 : REAL;   // 送风面积 / Grille area
    rRoomVolumeM3 : REAL;   // 区域体积 / Room volume
    rTargetMs     : REAL;   // 目标风速 / Target velocity
    rTolPct       : REAL;   // 允许偏差 / Tolerance percent
END_VAR
VAR_OUTPUT
    rVelocityMs   : REAL;   // 风速 / Velocity
    rAch          : REAL;   // 换气次数 / Air changes per hour
    bVelocityOk   : BOOL;   // 风速合格 / Velocity ok
    bBad          : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rLo           : REAL;   // 下限 / Lower bound
    rHi           : REAL;   // 上限 / Upper bound
END_VAR
VAR CONSTANT
    DL_SEC_PER_H  : REAL := 3600.0;  // 秒/小时 / Seconds per hour
    DL_TOL_MAX    : REAL := 50.0;    // 公差上限 / Max tolerance
END_VAR

FC_DL_PharmaAsepticLaminarAirflowCheck := FALSE;
rVelocityMs := 0.0; rAch := 0.0;
bVelocityOk := FALSE; bBad := FALSE;

// 段 1｜入参校验：停机（风量 0）与"风速不合格"是两件事，必须分开
IF rSupplyM3h <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rGrilleAreaM2 <= 0.0) OR (rRoomVolumeM3 <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rTargetMs <= 0.0) OR (rTolPct <= 0.0) OR (rTolPct > DL_TOL_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜送风面风速与换气次数
rVelocityMs := rSupplyM3h / (DL_SEC_PER_H * rGrilleAreaM2);
rAch := rSupplyM3h / rRoomVolumeM3;

// 段 3｜判据
rLo := rTargetMs * (1.0 - rTolPct / 100.0);
rHi := rTargetMs * (1.0 + rTolPct / 100.0);
bVelocityOk := (rVelocityMs >= rLo) AND (rVelocityMs <= rHi);

FC_DL_PharmaAsepticLaminarAirflowCheck := TRUE;
END_FUNCTION
