(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MachineServoFollowingErrorCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（磨削与精度）
 * 功能 (Function)       :
 *                         进给伺服跟随误差的理论预算。跟随误差不是「调不好」的玄学：速度前馈不足时误差约等于
 *                         v/Kv，加速度段还要叠加 a/Kv²；两者都以 µm 计，与位置环增益 Kv 的平方成反比。
 *                         本件给出理论误差（速度项 + 加速度项）并与公差比较，用来在加工前判断「这套参数能不能
 *                         做这个件」，而不是等超差后再回头调增益。注意这是理论下限：机械刚度、摩擦与编码器
 *                         分辨率都会让实测值更大，故判级留 20% 余量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《机床设计手册》进给伺服系统章（一阶无差系统 v/Kv 与 a/Kv² 误差式）、
 *                         ISO 10791 加工中心定位与跟随精度检验；20% 余量为独立工程经验约定。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         标准数学函数，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 速度 mm/s，加速度 mm/s2，增益 1/s，误差 µm。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rVelMmS   : REAL ｜ 该段进给速度 mm/s
// [IN   ] rAccMmS2  : REAL ｜ 该段加速度 mm/s2（匀速段可为 0）
// [IN   ] rKv       : REAL ｜ 位置环增益 Kv 1/s
// [IN   ] rTolUm    : REAL ｜ 允许跟随误差 µm
// [OUT  ] rErrVelUm : REAL ｜ 速度项误差 µm
// [OUT  ] rErrAccUm : REAL ｜ 加速度项误差 µm
// [OUT  ] rErrTotUm : REAL ｜ 理论总误差 µm（两项绝对值相加，取最坏）
// [OUT  ] nLevel    : INT  ｜ 0 充足 1 余量不足 2 理论即超差
// [OUT  ] bBad      : BOOL ｜ 入参非法
// 计算口径 / formula:
//   误差_速度 = v / Kv × 1000  [µm]（mm/s ÷ 1/s = mm，再 ×1000 折 µm）
//   误差_加速 = a / Kv² × 1000  [µm]
//   总误差 = |误差_速度| + |误差_加速|（最坏叠加，不取均方）
//   判级：总误差 × 1.2 > 公差 → 2；总误差 > 0.8 × 公差 → 1
// 调用示例 / usage:
//   rE := FC_DL_MachineServoFollowingErrorCalc(rVelMmS := 30.0, rAccMmS2 := 2000.0,
//           rKv := 25.0, rTolUm := 15.0, rErrVelUm => rEv, rErrAccUm => rEa,
//           rErrTotUm => rEt, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每段运动指令下发前预算一次）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 REAL 有效位约 7 位，微米级量值比较须留余量，不用等号判
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MachineServoFollowingErrorCalc : REAL
VAR_INPUT
    rVelMmS  : REAL;   // 进给速度 [mm/s] / Feed velocity
    rAccMmS2 : REAL;   // 加速度 [mm/s2] / Acceleration
    rKv      : REAL;   // 位置环增益 [1/s] / Position loop gain
    rTolUm   : REAL;   // 允许跟随误差 [um] / Tolerance
END_VAR
VAR_OUTPUT
    rErrVelUm : REAL;  // 速度项 [um] / Velocity term
    rErrAccUm : REAL;  // 加速度项 [um] / Acceleration term
    rErrTotUm : REAL;  // 理论总误差 [um] / Total theoretical error
    nLevel    : INT;   // 等级 / Level
    bBad      : BOOL;  // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_UM    : REAL := 1000.0;   // mm 折 um [-] / mm to um
    DL_MARG  : REAL := 1.2;      // 实测劣化余量 [-] / Field margin
    DL_NEAR  : REAL := 0.8;      // 接近带 [-] / Near band
END_VAR

// 段 1｜预置
FC_DL_MachineServoFollowingErrorCalc := -1.0;
rErrVelUm := 0.0;
rErrAccUm := 0.0;
rErrTotUm := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rVelMmS > -DL_BIG AND rVelMmS < DL_BIG)
   OR NOT (rAccMmS2 > -DL_BIG AND rAccMmS2 < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rKv > -DL_BIG AND rKv < DL_BIG) OR NOT (rTolUm > -DL_BIG AND rTolUm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸（Kv 为零则误差无穷；公差为零即零容忍）
IF (rKv <= 0.0) OR (rTolUm <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜两项误差（速度可负——反向运动，取绝对值参与最坏叠加）
rErrVelUm := ABS(rVelMmS) / rKv * DL_UM;
rErrAccUm := ABS(rAccMmS2) / (rKv * rKv) * DL_UM;
rErrTotUm := rErrVelUm + rErrAccUm;

// 段 5｜判级：先按实测劣化 20% 放，再比公差
IF rErrTotUm * DL_MARG > rTolUm THEN
    nLevel := 2;    // 理论即超差：换更高 Kv 或降速/降加速度
ELSIF rErrTotUm > DL_NEAR * rTolUm THEN
    nLevel := 1;    // 余量不足，实测很可能超
END_IF;

FC_DL_MachineServoFollowingErrorCalc := rErrTotUm;
END_FUNCTION
