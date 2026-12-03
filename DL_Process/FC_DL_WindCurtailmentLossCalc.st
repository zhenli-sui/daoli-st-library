(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindCurtailmentLossCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       :
 *   限电（curtailment）损失电量与损失率。电网调度下达出力上限后，可发功率与设定值
 *   之间的差额就是白扔的电，按 dt 积分成 kWh。现场常见错误是拿设定值当分母算损失率，
 *   限电 50% 时会得到 100% 这种荒唐值——分母必须是可发功率。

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
//   E_loss = (P_avail - P_set) · dt / 3600   [kWh]
//   loss_ratio = E_loss / (P_avail · dt / 3600)，分母为可发功率
//   P_set >= P_avail 视为未限电，损失为 0（不允许出现负损失）
// 调用示例 / usage:
//   rE := FC_DL_WindCurtailmentLossCalc(rPowerAvailKw := 1800.0, rPowerSetKw := 900.0,
//         rDtS := 1.0, rLossKwh => rL, rLossRatio => rR, bCurtailed => bC);
// 扫描周期 / 100 ms（机组主控任务；10 min 统计窗由调用方累加）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_WindCurtailmentLossCalc : REAL
VAR_INPUT
    rPowerAvailKw : REAL;   // 当前可发功率 [kW] / available power
    rPowerSetKw   : REAL;   // 调度设定上限 [kW] / set point
    rDtS          : REAL;   // 本拍周期 [s] / cycle time
END_VAR
VAR_OUTPUT
    rLossKwh    : REAL;   // 本拍损失电量 [kWh] / loss energy
    rLossRatio  : REAL;   // 损失率 [0..1] / loss ratio
    bCurtailed  : BOOL;   // 处于限电 / curtailed
END_VAR
VAR CONSTANT
    DL_SEC_PER_H : REAL := 3600.0;   // s→h
END_VAR
VAR
    rDelta : REAL;   // 差额功率 [kW]
    rEnergy: REAL;   // 可发电量 [kWh]
END_VAR

// 段 1｜预置
rLossKwh := 0.0;
rLossRatio := 0.0;
bCurtailed := FALSE;

// 段 2｜周期闸
IF rDtS <= 0.0 THEN
    RETURN;
END_IF;

// 段 3｜差额（负值即未限电）
rDelta := rPowerAvailKw - rPowerSetKw;
IF rDelta <= 0.0 THEN
    RETURN;
END_IF;
bCurtailed := TRUE;

// 段 4｜电量与损失率
rEnergy := rPowerAvailKw * rDtS / DL_SEC_PER_H;
rLossKwh := rDelta * rDtS / DL_SEC_PER_H;
IF rEnergy > 0.0 THEN
    rLossRatio := rLossKwh / rEnergy;
    IF rLossRatio > 1.0 THEN
        rLossRatio := 1.0;    // 设定值可为 0，损失率上限裁到 100%
    END_IF;
END_IF;
FC_DL_WindCurtailmentLossCalc := rLossKwh;
END_FUNCTION
