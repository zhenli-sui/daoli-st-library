(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasticExtrudBarrelHeatBalance
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑挤出（机筒温区热平衡）
 * 功能 (Function)       :
 *   单区机筒加热功率平衡：需要加热 = 熔体带走 + 机筒自然散热 + 升温存量 - 螺杆剪切自生热。
 *   挤出开机最常见的误判是"温控表到了就开始喂料"，实际机筒存量热没补够，前 10 分钟熔体
 *   温度欠 20~30 °C，导致出口厚度偏薄；本件把这三项拆开算，给"还差多少 kW / 还差多少分钟"。
 * 溯源 (Origin)         : 道莅自研 · 依据 <塑料挤出机设计手册> 第 4 章机筒加热功率与
 *                         <SPI 挤出工艺指南> 第 3 节温区设定；公式自实现，无外部代码
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 功率 W、质量流 kg/h、比热 kJ/(kg·K)、温升 K、时间 s；
 *                         机筒质量含螺杆折算（×1.15 经验系数由调用方给）
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rMassFlowKgH   产量（质量流）[kg/h]
//   rCpKjKgK       熔体比热 [kJ/(kg·K)]，PP 约 2.0、PE 约 2.2、PC 约 1.5
//   rMeltDeltaK    设定熔温 - 进料温度 [K]
//   rBarrelMassKg  该区机筒+螺杆折算质量 [kg]，钢比热约 0.49 kJ/(kg·K)
//   rBarrelLossW   该区自然散热功率（表面对流辐射，实测或按表面积估算）[W]
//   rShearHeatW    螺杆剪切自生热（由转速与黏度折算）[W]
//   rHeaterKw      该区加热器额定功率 [kW]
// 计算口径 / formula:
//   P_melt   = m_dot × cp × dT / 3600                     [kW]
//   P_stock  = M_barrel × 0.49 × dT_set / t_heatup / 1000  [kW]（升温存量，按给定升温时间摊）
//   P_need   = P_melt + P_loss + P_stock - P_shear
//   t_reach  = M_barrel × 0.49 × dT_gap / ((P_heater - P_need_steady) × 1000) [s]
// 调用示例 / usage:
//   rNeed := FC_DL_PlasticExtrudBarrelHeatBalance(rMassFlowKgH := 180.0, rCpKjKgK := 2.0,
//            rMeltDeltaK := 200.0, rBarrelMassKg := 120.0, rBarrelLossW := 1800.0,
//            rShearHeatW := 3200.0, rHeaterKw := 9.0, rHeatupS := 1800.0,
//            rTempGapK := 25.0, rLoadPct => rLoad, rReachS => rReach);
// 扫描周期 / 按需（换规格/开机升温时调用；稳态每 5 s 复算一次）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasticExtrudBarrelHeatBalance : REAL
VAR_INPUT
    rMassFlowKgH   : REAL;   // 产量 [kg/h]
    rCpKjKgK       : REAL;   // 熔体比热 [kJ/(kg·K)]
    rMeltDeltaK    : REAL;   // 设定熔温-进料温度 [K]
    rBarrelMassKg  : REAL;   // 机筒折算质量 [kg]
    rBarrelLossW   : REAL;   // 自然散热 [W]
    rShearHeatW    : REAL;   // 剪切自生热 [W]
    rHeaterKw      : REAL;   // 加热器额定 [kW]
    rHeatupS       : REAL;   // 开机升温目标时间 [s]
    rTempGapK      : REAL;   // 当前温度距设定 [K]
END_VAR
VAR_OUTPUT
    rNeedKw        : REAL;   // 稳态所需加热功率 [kW]
    rLoadPct       : REAL;   // 加热器负载率 [%]
    rReachS        : REAL;   // 达到设定还需时间 [s]，-1 表示达不到
    bHeaterSat     : BOOL;   // TRUE = 加热器功率饱和，缺口存在
END_VAR
VAR CONSTANT
    DL_STEEL_CP : REAL := 0.49;    // 钢比热 kJ/(kg·K)
    DL_S_PER_H  : REAL := 3600.0;
    DL_100      : REAL := 100.0;
END_VAR
VAR
    rPMelt  : REAL;
    rPStock : REAL;
    rNet    : REAL;
    rAvail  : REAL;
END_VAR

rNeedKw := 0.0;
rLoadPct := 0.0;
rReachS := 0.0;
bHeaterSat := FALSE;

// 段 1｜熔体带走的热
rPMelt := rMassFlowKgH * rCpKjKgK * rMeltDeltaK / DL_S_PER_H;

// 段 2｜升温存量热（按给定升温时间摊到单位时间）
rPStock := 0.0;
IF rHeatupS > 0.0 THEN
    rPStock := rBarrelMassKg * DL_STEEL_CP * rMeltDeltaK / rHeatupS;
END_IF;

// 段 3｜净需求（扣自生热），不得为负
rNeedKw := rPMelt + rPStock + rBarrelLossW / 1000.0 - rShearHeatW / 1000.0;
IF rNeedKw < 0.0 THEN
    rNeedKw := 0.0;
END_IF;
rNet := rNeedKw;

// 段 4｜负载率与饱和判定
IF rHeaterKw > 0.0 THEN
    rLoadPct := rNet / rHeaterKw * DL_100;
    bHeaterSat := rNeedKw >= rHeaterKw;
ELSE
    bHeaterSat := TRUE;
END_IF;

// 段 5｜还要多久才能补上当前温差（无温差则 0）
rReachS := 0.0;
IF rTempGapK > 0.0 THEN
    rAvail := rHeaterKw - rNeedKw;
    IF rAvail > 0.0 THEN
        rReachS := rBarrelMassKg * DL_STEEL_CP * rTempGapK / rAvail;
    ELSE
        rReachS := -1.0;
    END_IF;
END_IF;

FC_DL_PlasticExtrudBarrelHeatBalance := rNeedKw;
END_FUNCTION
