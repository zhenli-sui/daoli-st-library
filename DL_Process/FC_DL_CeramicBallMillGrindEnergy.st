(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicBallMillGrindEnergy
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   球磨机吨料比能耗核算：扣除空载损耗后按台时产量折算 kWh/t，并与目标能耗比对给出超耗量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 4100（陶瓷砖）、GB/T 3810 系列试验方法、JC/T 465（陶瓷工业窑炉热平衡测定与计算方法）、GB 50546 陶瓷工厂设计规范、《建筑陶瓷工艺学》（球磨比能耗/喷雾造粒热耗）、ISO 13006 尺寸与表面质量分级
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；空载功率与负载率分开计，避免把装机功率当实际功耗
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rMotorKw       : REAL                     ｜ 主电机额定功率（kW）
// [IN  ] rLoadFactor    : REAL                     ｜ 平均负载率（0..1）
// [IN  ] rIdleKw        : REAL                     ｜ 空载功率（kW）
// [IN  ] rThroughputTph : REAL                     ｜ 台时产量（t/h）
// [IN  ] rTargetKwhT    : REAL                     ｜ 目标比能耗（kWh/t）
// [OUT ] rSpecKwhT      : REAL                     ｜ 实际比能耗（kWh/t）
// [OUT ] rOverKwhT      : REAL                     ｜ 超目标量（kWh/t，负值为优）
// [OUT ] bOverTarget    : BOOL                     ｜ 是否超目标
// [OUT ] rNetKw         : REAL                     ｜ 净研磨功率（kW）
// [LOC ] rGross         : REAL                     ｜ 毛功率
// [LOC ] rNet           : REAL                     ｜ 净功率
// 计算口径 / formula:
//   net=rated*load-idle；spec=net/tph；over=spec-target；over>0 判超耗
// 调用示例 / usage:
//   r := FC_DL_CeramicBallMillGrindEnergy(rMotorKw := 500.0, rLoadFactor := 0.92, rIdleKw := 60.0,
//                rThroughputTph := 25.0, rTargetKwhT := 18.0, rSpecKwhT => 16.0,
//                rOverKwhT => -2.0, bOverTarget => FALSE, rNetKw => {'rMotorKw': 500.0, 'rLoadFactor': 0.92, 'rIdleKw': 60.0, 'rThroughputTph': 25.0, 'rTargetKwhT': 18.0});
//   // 净功率 400 kW、25 t/h → 16 kWh/t，低于目标 2 kWh/t → rSpecKwhT=16.0；rOverKwhT=-2.0；bOverTarget=FALSE；rNetKw={'rMotorKw': 500.0, 'rLoadFactor': 0.92, 'rIdleKw': 60.0, 'rThroughputTph': 25.0, 'rTargetKwhT': 18.0}
// 扫描周期 / scan:  每班统计一次或每 10 min 滚动平均；瞬时值受喂料波动影响大，不宜单片判定
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CeramicBallMillGrindEnergy : BOOL
VAR_INPUT
    rMotorKw       : REAL                      ;  // 主电机额定功率（kW） / 
    rLoadFactor    : REAL                      ;  // 平均负载率（0..1） / 
    rIdleKw        : REAL                      ;  // 空载功率（kW） / 
    rThroughputTph : REAL                      ;  // 台时产量（t/h） / 
    rTargetKwhT    : REAL                      ;  // 目标比能耗（kWh/t） / 
END_VAR
VAR_OUTPUT
    rSpecKwhT      : REAL                      ;  // 实际比能耗（kWh/t） / 
    rOverKwhT      : REAL                      ;  // 超目标量（kWh/t，负值为优） / 
    bOverTarget    : BOOL                      ;  // 是否超目标 / 
    rNetKw         : REAL                      ;  // 净研磨功率（kW） / 
END_VAR
VAR
    rGross         : REAL                      ;  // 毛功率 / 
    rNet           : REAL                      ;  // 净功率 / 
END_VAR
VAR CONSTANT
    TPH_MIN                   : REAL     := 0.01             ;  // 产量下限防除零 / min throughput
END_VAR
rGross := rMotorKw * rLoadFactor;
rNet := rGross - rIdleKw;
IF rNet < 0.0 THEN
    rNet := 0.0;
END_IF;
rNetKw := rNet;
IF rThroughputTph > TPH_MIN THEN
    rSpecKwhT := rNet / rThroughputTph;
ELSE
    rSpecKwhT := 0.0;
END_IF;
rOverKwhT := rSpecKwhT - rTargetKwhT;
bOverTarget := rOverKwhT > 0.0;
END_FUNCTION
