(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindWakeDeficitCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       :
 *   上游机组尾流对下游机组的能量折减（Jensen 拓扑模型）。速度亏损
 *   delta=(1-sqrt(1-Ct))·(D/(D+2kx))^2，x 以风轮直径为单位；下游出力按 (1-delta)^3 折。
 *   用于机位排布复核与场站级 AGC 分配：同一来流方向下第二排只能拿到 70~80%，
 *   若按自由流分配功率指令，第二排会长期欠发而第一排超发。

 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61400-1:2019（载荷工况与湍流等级）、IEC 61400-12-1:2017（功率曲线与空气密度归一化）、GB/T 18451.2 风力发电机组功率特性、DNV-ST-0126 支撑结构疲劳、《风力发电机组设计与制造》气动与传动章、《风电场工程技术手册》尾流与限电章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯实数与整数运算，
 *                         零厂商私有库；不做通信收发，只做机组级工艺量计算
 * 接口约定 (Contract)   : 所有工程量用 REAL，单位写在参数注释里；风速 m/s、功率 kW、
 *                         温度 degC、时间 s。输出越界一律钳位并置标志，不向上抛异常
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   x 以直径 D 归一：D/(D+2k·x·D) = 1/(1+2k·x)
//   delta = (1 - sqrt(1-Ct)) · 1/(1+2k·x)^2
//   P_ratio = (1-delta)^3（能量按 v^3，忽略湍流掺混增强）
// 调用示例 / usage:
//   rDef := FC_DL_WindWakeDeficitCalc(rThrustCoef := 0.78, rSpacingD := 7.0,
//          rWakeDecayK := 0.075, rVelocityDeficit => rD, rPowerRatio => rPr,
//          bValid => bOk);
// 扫描周期 / 100 ms（机组主控任务；10 min 统计窗由调用方累加）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_WindWakeDeficitCalc : REAL
VAR_INPUT
    rThrustCoef : REAL;   // 上游机组推力系数 Ct [-]
    rSpacingD   : REAL;   // 机间距 [风轮直径倍数] / spacing in diameters
    rWakeDecayK : REAL;   // 尾流衰减系数 k [-]，陆上 0.075、海上 0.05
END_VAR
VAR_OUTPUT
    rVelocityDeficit : REAL;   // 速度亏损 [0..1] / velocity deficit
    rPowerRatio      : REAL;   // 下游出力比 [0..1] / power ratio
    bValid           : BOOL;   // Ct 在可用范围 / valid
END_VAR
VAR CONSTANT
    DL_ONE : REAL := 1.0;
END_VAR
VAR
    rBase : REAL;   // 1-sqrt(1-Ct)
    rSpread : REAL; // 尾流扩张比
    rDef : REAL;    // 亏损
END_VAR

// 段 1｜预置
rVelocityDeficit := 0.0;
rPowerRatio := 1.0;
bValid := FALSE;

// 段 2｜参数闸：Ct 必须在 (0,1)，否则 sqrt 出虚数
IF (rThrustCoef <= 0.0) OR (rThrustCoef >= DL_ONE) THEN
    RETURN;
END_IF;
IF (rSpacingD <= 0.0) OR (rWakeDecayK <= 0.0) THEN
    RETURN;
END_IF;

// 段 3｜尾流扩张与亏损
rBase := DL_ONE - SQRT(DL_ONE - rThrustCoef);
rSpread := DL_ONE / (DL_ONE + 2.0 * rWakeDecayK * rSpacingD);
rDef := rBase * rSpread * rSpread;
IF rDef > 0.95 THEN
    rDef := 0.95;    // 极端排布保护，避免下游出力为 0
END_IF;
rVelocityDeficit := rDef;

// 段 4｜出力比
rPowerRatio := (DL_ONE - rDef) * (DL_ONE - rDef) * (DL_ONE - rDef);
bValid := TRUE;
FC_DL_WindWakeDeficitCalc := rDef;
END_FUNCTION
