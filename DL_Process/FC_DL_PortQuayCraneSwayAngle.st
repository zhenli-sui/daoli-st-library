(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortQuayCraneSwayAngle
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头（岸桥吊载摆动）
 * 功能 (Function)       :
 *   岸桥吊载摆动估计：起升绳长决定单摆周期，小车加速度决定激励幅值。
 *   防摇算法要的不是"摆了多少度"的仪表值，而是"下一段减速该给多少补偿"——
 *   本件由绳长与加速度给摆角估计与防摇增益，避免长绳短绳用同一组参数。
 * 溯源 (Origin)         : 道莅自研 · 依据 <岸桥起重机电气控制系统> 第 6 节防摇控制 与 <起重机动载系数> 单摆模型
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 绳长 m、加速度 m/s2、周期 s；摆角为小角度近似（<15° 时误差 <2%）
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rRopeLenM     起升绳长（吊具到小车）[m]
//   rTrolleyAcc   小车加速度 [m/s2]（正=向岸，负=向海）
//   rGravity      重力加速度 [m/s2]（取 9.81）
//   rDampRatio    阻尼比（无防摇时 0.02~0.05）
// 计算口径 / formula:
//   w_n = sqrt(g / L)                        自然角频率 [rad/s]
//   T   = 2π / w_n                           摆动周期 [s]
//   θ_ss ≈ a / g                             稳态偏角（小角度）[rad]
//   gain = 1 / (1 - 2ζ²) 量级修正             防摇增益参考（用于速度前馈）
// 调用示例 / usage:
//   rTheta := FC_DL_PortQuayCraneSwayAngle(rRopeLenM := 18.0, rTrolleyAcc := 1.2,
//           rGravity := 9.81, rDampRatio := 0.03, rPeriodS => rT, rGain => rGain);
// 扫描周期 / 每 50 ms（与起升/小车速度环同周期）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortQuayCraneSwayAngle : REAL
VAR_INPUT
    rRopeLenM   : REAL;  // 绳长 [m]
    rTrolleyAcc : REAL;  // 小车加速度 [m/s2]
    rGravity    : REAL;  // 重力加速度 [m/s2]
    rDampRatio  : REAL;  // 阻尼比
END_VAR
VAR_OUTPUT
    rPeriodS    : REAL;  // 摆动周期 [s]
    rGain       : REAL;  // 防摇前馈增益
    bShortRope  : BOOL;  // TRUE = 绳长 <3 m，防摇效果显著变差
END_VAR
VAR CONSTANT
    DL_2PI  : REAL := 6.283185;
    DL_1000 : REAL := 1000.0;
    DL_ZERO : REAL := 0.0001;
END_VAR
VAR
    rWn : REAL;
    rTh : REAL;
    rG  : REAL;
END_VAR

// 段 1｜预置
rPeriodS := 0.0;
rGain := 1.0;
bShortRope := FALSE;
rTh := 0.0;

// 段 2｜自然频率与周期（绳长过短时周期趋零，防摇窗口消失）
IF rRopeLenM > DL_ZERO THEN
    rWn := SQRT(rGravity / rRopeLenM);
    IF rWn > DL_ZERO THEN
        rPeriodS := DL_2PI / rWn;
    END_IF;
    IF rRopeLenM < 3.0 THEN
        bShortRope := TRUE;
    END_IF;
END_IF;

// 段 3｜稳态偏角与防摇增益
IF rGravity > DL_ZERO THEN
    rTh := rTrolleyAcc / rGravity;
END_IF;
rG := 1.0 - 2.0 * rDampRatio * rDampRatio;
IF rG > DL_ZERO THEN
    rGain := 1.0 / rG;
END_IF;

FC_DL_PortQuayCraneSwayAngle := rTh;
END_FUNCTION
