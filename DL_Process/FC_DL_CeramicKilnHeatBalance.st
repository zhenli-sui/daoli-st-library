(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicKilnHeatBalance
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   辊道窑热平衡：燃料输入、坯体与水分有效吸热、烟气显热、窑体散热四路核算，输出热效率与未计损失。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 4100（陶瓷砖）、GB/T 3810 系列试验方法、JC/T 465（陶瓷工业窑炉热平衡测定与计算方法）、GB 50546 陶瓷工厂设计规范、《建筑陶瓷工艺学》（球磨比能耗/喷雾造粒热耗）、ISO 13006 尺寸与表面质量分级
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；按 JC/T 465 的热平衡口径，未计损失 = 输入 - 已计各项，可为负（说明计量偏差）
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rFuelNm3h      : REAL                     ｜ 燃气流量（Nm³/h）
// [IN  ] rLhv           : REAL                     ｜ 燃气低位热值（kJ/Nm³）
// [IN  ] rProdKgH       : REAL                     ｜ 出窑制品量（kg/h）
// [IN  ] rCpProd        : REAL                     ｜ 制品比热（kJ/(kg·K)）
// [IN  ] rTinC          : REAL                     ｜ 入窑温度（°C）
// [IN  ] rToutC         : REAL                     ｜ 出窑温度（°C）
// [IN  ] rWaterKgH      : REAL                     ｜ 入窑水分（kg/h）
// [IN  ] rFlueKgH       : REAL                     ｜ 烟气量（kg/h）
// [IN  ] rTflueC        : REAL                     ｜ 烟气温度（°C）
// [IN  ] rWallKw        : REAL                     ｜ 窑体散热（kW）
// [OUT ] rInKw          : REAL                     ｜ 输入热功率（kW）
// [OUT ] rUsefulKw      : REAL                     ｜ 有效吸热（kW）
// [OUT ] rFlueKw        : REAL                     ｜ 烟气带走（kW）
// [OUT ] rEffPct        : REAL                     ｜ 热效率（%）
// [OUT ] rUnaccPct      : REAL                     ｜ 未计损失占输入（%）
// [LOC ] rSolid         : REAL                     ｜ 制品吸热
// [LOC ] rVap           : REAL                     ｜ 水分吸热
// [LOC ] rFlue          : REAL                     ｜ 烟气显热
// [LOC ] rResid         : REAL                     ｜ 残差
// 计算口径 / formula:
//   in=fuel*LHV/3600；useful=[prod*cp*ΔT+water*(hfg+cp*ΔT)]/3600；flue=flue*cp*(Tf-20)/3600；eff=useful/in
// 调用示例 / usage:
//   r := FC_DL_CeramicKilnHeatBalance(rFuelNm3h := 1000.0, rLhv := 35880.0, rProdKgH := 20000.0,
//                rCpProd := 1.0, rTinC := 20.0, rToutC := 1180.0,
//                rWaterKgH := 500.0, rFlueKgH := 12000.0, rTflueC := 350.0,
//                rWallKw := 800.0, rInKw => 9966.6667, rUsefulKw => 7432.3278,
//                rFlueKw => 1155.0, rEffPct => 74.5719, rUnaccPct => 5.8128);
//   // 输入 9,967 kW、有效 7,466 kW → 效率 74.9%，未计损失 5.5% → rInKw=9966.6667；rUsefulKw=7432.3278；rFlueKw=1155.0；rEffPct=74.5719；rUnaccPct=5.8128
// 扫描周期 / scan:  每班一次（8 h 热平衡测定）；瞬时值需累计 1 h 以上才有意义
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CeramicKilnHeatBalance : BOOL
VAR_INPUT
    rFuelNm3h      : REAL                      ;  // 燃气流量（Nm³/h） / 
    rLhv           : REAL                      ;  // 燃气低位热值（kJ/Nm³） / 
    rProdKgH       : REAL                      ;  // 出窑制品量（kg/h） / 
    rCpProd        : REAL                      ;  // 制品比热（kJ/(kg·K)） / 
    rTinC          : REAL                      ;  // 入窑温度（°C） / 
    rToutC         : REAL                      ;  // 出窑温度（°C） / 
    rWaterKgH      : REAL                      ;  // 入窑水分（kg/h） / 
    rFlueKgH       : REAL                      ;  // 烟气量（kg/h） / 
    rTflueC        : REAL                      ;  // 烟气温度（°C） / 
    rWallKw        : REAL                      ;  // 窑体散热（kW） / 
END_VAR
VAR_OUTPUT
    rInKw          : REAL                      ;  // 输入热功率（kW） / 
    rUsefulKw      : REAL                      ;  // 有效吸热（kW） / 
    rFlueKw        : REAL                      ;  // 烟气带走（kW） / 
    rEffPct        : REAL                      ;  // 热效率（%） / 
    rUnaccPct      : REAL                      ;  // 未计损失占输入（%） / 
END_VAR
VAR
    rSolid         : REAL                      ;  // 制品吸热 / 
    rVap           : REAL                      ;  // 水分吸热 / 
    rFlue          : REAL                      ;  // 烟气显热 / 
    rResid         : REAL                      ;  // 残差 / 
END_VAR
VAR CONSTANT
    AMB_C                     : REAL     := 20.0             ;  // 环境基准温度 / ambient
    CP_FLUE                   : REAL     := 1.05             ;  // 烟气比热 kJ/(kg·K) / flue cp
    CP_W                      : REAL     := 4.186            ;  // 水比热 / water cp
    HFG                       : REAL     := 2257.0           ;  // 汽化潜热 / latent
END_VAR
rInKw := rFuelNm3h * rLhv / 3600.0;
rSolid := rProdKgH * rCpProd * (rToutC - rTinC);
rVap := rWaterKgH * (HFG + CP_W * (rToutC - rTinC));
rUsefulKw := (rSolid + rVap) / 3600.0;
rFlue := rFlueKgH * CP_FLUE * (rTflueC - AMB_C);
rFlueKw := rFlue / 3600.0;
IF rInKw > 0.001 THEN
    rEffPct := 100.0 * rUsefulKw / rInKw;
    rResid := rInKw - rUsefulKw - rFlueKw - rWallKw;
    rUnaccPct := 100.0 * rResid / rInKw;
ELSE
    rEffPct := 0.0;
    rUnaccPct := 0.0;
END_IF;
END_FUNCTION
