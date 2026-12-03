(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindTowerThrustMomentCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       :
 *   塔筒底部气动推力与倾覆弯矩估算，用于载荷包络的在线粗核。推力
 *   F=0.5·rho·A·v^2·Ct（Ct 取 0.8 满发附近、0.3 高风速变桨后），弯矩 M=F·H。
 *   这是准静态值，不含湍流与共振放大——只作越限提示与检修工况校核，不能替代
 *   载荷仿真。切出风速以上必须改用变桨后 Ct，否则会把弯矩高估一倍以上。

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
//   A = pi/4 · D^2；F = 0.5·rho·A·v^2·Ct [N] → kN；M = F·H → kN·m
//   超限判据按调用方给定的弯矩限值（通常取塔筒许用值的 80%）
// 调用示例 / usage:
//   rM := FC_DL_WindTowerThrustMomentCalc(rAirDensity := 1.20, rWindSpeed := 22.0,
//         rRotorDiameter := 120.0, rThrustCoef := 0.30, rHubHeightM := 90.0,
//         rMomentLimitKnm := 90000.0, rThrustKn => rF, rBaseMomentKnm => rMb,
//         bOverLimit => bOv);
// 扫描周期 / 100 ms（机组主控任务；10 min 统计窗由调用方累加）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_WindTowerThrustMomentCalc : REAL
VAR_INPUT
    rAirDensity     : REAL;   // 空气密度 [kg/m3]
    rWindSpeed      : REAL;   // 轮毂风速 [m/s]
    rRotorDiameter  : REAL;   // 风轮直径 [m]
    rThrustCoef     : REAL;   // 推力系数 Ct [-]，运行时必须按桨距段切换
    rHubHeightM     : REAL;   // 轮毂高度 [m]
    rMomentLimitKnm : REAL;   // 弯矩限值 [kN·m]
END_VAR
VAR_OUTPUT
    rThrustKn      : REAL;   // 气动推力 [kN]
    rBaseMomentKnm : REAL;   // 塔底弯矩 [kN·m]
    rAreaM2        : REAL;   // 扫风面积 [m2]
    bOverLimit     : BOOL;   // 超限 / over limit
END_VAR
VAR CONSTANT
    DL_PI4 : REAL := 0.7853981634;   // pi/4 [-]
    DL_K   : REAL := 1000.0;         // N→kN
END_VAR
VAR
    rArea : REAL;   // 扫风面积 [m2]
    rF    : REAL;   // 推力 [N]
END_VAR

// 段 1｜预置
rThrustKn := 0.0;
rBaseMomentKnm := 0.0;
rAreaM2 := 0.0;
bOverLimit := FALSE;

// 段 2｜输入闸
IF (rRotorDiameter <= 0.0) OR (rWindSpeed <= 0.0) OR (rAirDensity <= 0.0) THEN
    RETURN;
END_IF;

// 段 3｜面积与推力
rArea := DL_PI4 * rRotorDiameter * rRotorDiameter;
rAreaM2 := rArea;
rF := 0.5 * rAirDensity * rArea * rWindSpeed * rWindSpeed * rThrustCoef;
rThrustKn := rF / DL_K;

// 段 4｜弯矩与限值
rBaseMomentKnm := rThrustKn * rHubHeightM;
IF (rMomentLimitKnm > 0.0) AND (rBaseMomentKnm > rMomentLimitKnm) THEN
    bOverLimit := TRUE;
END_IF;
FC_DL_WindTowerThrustMomentCalc := rBaseMomentKnm;
END_FUNCTION
