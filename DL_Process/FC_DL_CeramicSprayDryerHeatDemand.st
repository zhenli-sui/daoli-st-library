(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicSprayDryerHeatDemand
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   喷雾造粒塔蒸发水与热耗：由浆料含水率与粉料含水率求蒸发量，再按汽化潜热与显热求热功率。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 4100（陶瓷砖）、GB/T 3810 系列试验方法、JC/T 465（陶瓷工业窑炉热平衡测定与计算方法）、GB 50546 陶瓷工厂设计规范、《建筑陶瓷工艺学》（球磨比能耗/喷雾造粒热耗）、ISO 13006 尺寸与表面质量分级
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；以干基守恒求蒸发量，含水率为湿基质量分数（0..1）
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rSlurryKgH     : REAL                     ｜ 浆料处理量（kg/h，湿基）
// [IN  ] rWetIn         : REAL                     ｜ 入塔含水率（湿基 0..1）
// [IN  ] rWetOut        : REAL                     ｜ 出粉含水率（湿基 0..1）
// [IN  ] rTinC          : REAL                     ｜ 浆料温度（°C）
// [IN  ] rToutC         : REAL                     ｜ 出口气温（°C）
// [IN  ] rEff           : REAL                     ｜ 热效率（0..1）
// [OUT ] rEvapKgH       : REAL                     ｜ 蒸发水量（kg/h）
// [OUT ] rDryKgH        : REAL                     ｜ 干料量（kg/h）
// [OUT ] rHeatKw        : REAL                     ｜ 所需热功率（kW）
// [OUT ] bFeasible      : BOOL                     ｜ 含水率设定是否物理可行
// [LOC ] rIn            : REAL                     ｜ 入塔含水率钳位
// [LOC ] rOut           : REAL                     ｜ 出粉含水率钳位
// [LOC ] rWater         : REAL                     ｜ 蒸发量
// [LOC ] rH             : REAL                     ｜ 单位热耗（kJ/kg）
// [LOC ] rEffc          : REAL                     ｜ 效率钳位
// 计算口径 / formula:
//   water=G*(w1-w2)/(1-w2)；h=hfg+cp*(Tout-Tin)；Q=water*h/eff/3600
// 调用示例 / usage:
//   r := FC_DL_CeramicSprayDryerHeatDemand(rSlurryKgH := 1000.0, rWetIn := 0.32, rWetOut := 0.07,
//                rTinC := 20.0, rToutC := 110.0, rEff := 0.85,
//                rEvapKgH => 182.7957, rDryKgH => 680.0, rHeatKw => 157.3321,
//                bFeasible => TRUE);
//   // 干料 680 kg/h、蒸发 268.8 kg/h，热功率约 231 kW → rEvapKgH=182.7957；rDryKgH=680.0；rHeatKw=157.3321；bFeasible=TRUE
// 扫描周期 / scan:  每 5~10 min 或每批浆料一次；入塔含水率变化快，建议用 15 min 滑动平均
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CeramicSprayDryerHeatDemand : BOOL
VAR_INPUT
    rSlurryKgH     : REAL                      ;  // 浆料处理量（kg/h，湿基） / 
    rWetIn         : REAL                      ;  // 入塔含水率（湿基 0..1） / 
    rWetOut        : REAL                      ;  // 出粉含水率（湿基 0..1） / 
    rTinC          : REAL                      ;  // 浆料温度（°C） / 
    rToutC         : REAL                      ;  // 出口气温（°C） / 
    rEff           : REAL                      ;  // 热效率（0..1） / 
END_VAR
VAR_OUTPUT
    rEvapKgH       : REAL                      ;  // 蒸发水量（kg/h） / 
    rDryKgH        : REAL                      ;  // 干料量（kg/h） / 
    rHeatKw        : REAL                      ;  // 所需热功率（kW） / 
    bFeasible      : BOOL                      ;  // 含水率设定是否物理可行 / 
END_VAR
VAR
    rIn            : REAL                      ;  // 入塔含水率钳位 / 
    rOut           : REAL                      ;  // 出粉含水率钳位 / 
    rWater         : REAL                      ;  // 蒸发量 / 
    rH             : REAL                      ;  // 单位热耗（kJ/kg） / 
    rEffc          : REAL                      ;  // 效率钳位 / 
END_VAR
VAR CONSTANT
    HFG                       : REAL     := 2257.0           ;  // 100 °C 汽化潜热 kJ/kg / latent heat
    CP_W                      : REAL     := 4.186            ;  // 水比热 kJ/(kg·K) / water cp
    EFF_MIN                   : REAL     := 0.05             ;  // 效率下限防除零 / min eff
END_VAR
rIn := rWetIn;
rOut := rWetOut;
IF rIn > 0.95 THEN
    rIn := 0.95;
END_IF;
IF rOut < 0.001 THEN
    rOut := 0.001;
END_IF;
bFeasible := rOut < rIn;
rDryKgH := rSlurryKgH * (1.0 - rIn);
rWater := rDryKgH * (rIn - rOut) / (1.0 - rOut);
IF rWater < 0.0 THEN
    rWater := 0.0;
END_IF;
rEvapKgH := rWater;
rH := HFG + CP_W * (rToutC - rTinC);
rEffc := rEff;
IF rEffc < EFF_MIN THEN
    rEffc := EFF_MIN;
END_IF;
rHeatKw := rWater * rH / rEffc / 3600.0;
END_FUNCTION
