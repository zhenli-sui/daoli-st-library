(*==============================================================================
 * 组件名称 (Component)  : FC_DL_McRigidTappingSync
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（加工辅助设备与换刀/测量层）
 * 功能 (Function)       :
 *   刚性攻丝主轴—进给同步误差：理论进给 = 螺距 × 转速，实际进给与理论之差
 *   即同步误差；按孔深累积可得螺纹牙型偏差。误差超过螺距的 2% 就会啃牙，
 *   所以本件把误差百分比与容许上限一起输出，供伺服增益整定参考。

 * 溯源 (Origin)         : 道莅自研 · 依据 GB/T 193 螺纹基本牙型、机床刚性攻丝（同步攻丝）主轴进给同步通用规程
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/BOOL
 * 接口约定 (Contract)   : 螺距 mm、转速 rpm、实际进给 mm/min、孔深 mm
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rPitch     : REAL                   ｜ 螺距 [mm]
// [IN  ] rRpm       : REAL                   ｜ 主轴转速 [rpm]
// [IN  ] rFeedMmMin : REAL                   ｜ 实际进给 [mm/min]
// [IN  ] rDepthMm   : REAL                   ｜ 攻丝深度 [mm]
// [IN  ] rAccumPitch: REAL                   ｜ 转过圈数（可选 0=按深度推算）
// [OUT ] rFeedIdeal : REAL                   ｜ 理论进给 [mm/min]
// [OUT ] rErrPct    : REAL                   ｜ 同步误差 [%]
// [OUT ] rPitchDev  : REAL                   ｜ 每转螺距偏差 [mm]
// [OUT ] bSyncOk    : BOOL                   ｜ TRUE = 误差在 2% 内
// 计算口径 / formula:
//   理论进给 = rPitch × rRpm ；误差% = (实际 − 理论)/理论 × 100
//   每转偏差 = rPitch × 误差%/100 ；累积 = 每转偏差 × 圈数（圈数 = 深度/螺距）
// 调用示例 / usage:
//   bOk := FC_DL_McRigidTappingSync(rPitch := 1.5, rRpm := 800.0, rFeedMmMin := 1215.0,
//           rDepthMm := 30.0, rAccumPitch := 0.0,
//           rFeedIdeal => rF, rErrPct => rE, rPitchDev => rD, bSyncOk => bOk);
//     // 理论 1200，误差 +1.25%，每转偏 0.019 mm，合格
// 扫描周期 / scan: 每孔攻丝前整定一次（或每 100 孔校准）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_McRigidTappingSync : REAL
VAR_INPUT
    rPitch      : REAL;   // 螺距 [mm]
    rRpm        : REAL;   // 转速 [rpm]
    rFeedMmMin  : REAL;   // 实际进给 [mm/min]
    rDepthMm    : REAL;   // 深度 [mm]
    rAccumPitch : REAL;   // 圈数（0=自动）
END_VAR
VAR_OUTPUT
    rFeedIdeal  : REAL;   // 理论进给 [mm/min]
    rErrPct     : REAL;   // 误差 [%]
    rPitchDev   : REAL;   // 每转偏差 [mm]
    bSyncOk     : BOOL;   // 合格
END_VAR
VAR CONSTANT
    DL_PCT : REAL := 100.0;
    DL_LIM : REAL := 2.0;
    DL_EPS : REAL := 0.0001;
END_VAR
VAR
    rTurns : REAL;
END_VAR

rFeedIdeal := 0.0;
rErrPct := 0.0;
rPitchDev := 0.0;
bSyncOk := FALSE;

// 段 1｜理论进给
rFeedIdeal := rPitch * rRpm;

// 段 2｜同步误差
IF rFeedIdeal > DL_EPS THEN
    rErrPct := (rFeedMmMin - rFeedIdeal) / rFeedIdeal * DL_PCT;
    rPitchDev := rPitch * rErrPct / DL_PCT;
    IF rErrPct < 0.0 THEN
        IF (-rErrPct) <= DL_LIM THEN
            bSyncOk := TRUE;
        END_IF;
    ELSE
        IF rErrPct <= DL_LIM THEN
            bSyncOk := TRUE;
        END_IF;
    END_IF;
END_IF;

// 段 3｜圈数参考（深度/螺距），供上层算累积牙型偏差
IF rAccumPitch <= 0.0 AND rPitch > DL_EPS THEN
    rTurns := rDepthMm / rPitch;
END_IF;
FC_DL_McRigidTappingSync := rErrPct;

END_FUNCTION
