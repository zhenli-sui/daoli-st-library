(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MarinePropulsionShaftPowerCalc
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶·推进
 * 功能 (Function)       :
 *   推进轴功率：由扭矩与转速换算。
 *     P[kW] = 2π·n[rpm]/60 · Q[N·m] / 1000
 *   为什么用扭矩而不是电功率：轴系效率、齿轮箱损失、轴带发电机分流都不在电端体现，
 *   能效指数 EEXI 核定必须用实测轴功率。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CCS《钢质海船入级规范》、IMO SOLAS 第 II-1 章稳性要求、IMO MARPOL 附则 VI 燃油粘度控制、ISO 7460 船舶水尺计重、GB/T 3471 甲板机械
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 取稳态值；扭矩信号需已扣除零点漂移
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fTorqueNm      : REAL                     ｜ 轴扭矩 N·m（0..200000）
// [IN  ] fRpm           : REAL                     ｜ 轴转速 r/min（0..300）
// [OUT ] fShaftKw       : REAL                     ｜ 轴功率 kW
// [OUT ] fAngVel        : REAL                     ｜ 角速度 rad/s
// [LOC ] fQ             : REAL                     ｜ 限幅扭矩
// [LOC ] fN             : REAL                     ｜ 限幅转速
// 计算口径 / formula:
//   P = 2π·n·Q/60/1000（kW）
// 调用示例 / usage:
//   r := FC_DL_MarinePropulsionShaftPowerCalc(fTorqueNm := 45000.0, fRpm := 120.0, fShaftKw => 565.4867,
//                fAngVel => 12.5664);
//   // 120 r/min、45 kN·m → 565.5 kW → fShaftKw=565.4867；fAngVel=12.5664
// 扫描周期 / scan:  每 1 s 调用（能效统计 1 min 平均）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MarinePropulsionShaftPowerCalc : BOOL
VAR_INPUT
    fTorqueNm      : REAL                      ;  // 轴扭矩 N·m（0..200000） / shaft torque
    fRpm           : REAL                      ;  // 轴转速 r/min（0..300） / shaft speed
END_VAR
VAR_OUTPUT
    fShaftKw       : REAL                      ;  // 轴功率 kW / shaft power
    fAngVel        : REAL                      ;  // 角速度 rad/s / angular velocity
END_VAR
VAR
    fQ             : REAL                      ;  // 限幅扭矩 / clamped torque
    fN             : REAL                      ;  // 限幅转速 / clamped speed
END_VAR
VAR CONSTANT
    R159_VER                  : REAL     := 1.0              ;  // 版本占位 / version
END_VAR
fQ := fTorqueNm;
IF fQ < 0.0 THEN fQ := 0.0; END_IF;
fN := fRpm;
IF fN < 0.0 THEN fN := 0.0; END_IF;

fAngVel := 2.0 * 3.14159265 * fN / 60.0;
fShaftKw := fAngVel * fQ / 1000.0;

FC_DL_MarinePropulsionShaftPowerCalc := fShaftKw > 0.0;
END_FUNCTION
