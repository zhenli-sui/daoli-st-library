(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicPolishingHeadWear
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7
 * 功能 (Function)       :
 *   抛光磨头寿命核算：按累计抛光面积占额定寿命面积的比例求磨损度与剩余寿命，输出换头预警。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 4100（陶瓷砖）、GB/T 3810 系列试验方法、JC/T 465（陶瓷工业窑炉热平衡测定与计算方法）、GB 50546 陶瓷工厂设计规范、《建筑陶瓷工艺学》（球磨比能耗/喷雾造粒热耗）、ISO 13006 尺寸与表面质量分级
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；磨损度按面积线性累积，超 100% 允许（表示超期使用），预警阈值可配
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rAreaDoneM2    : REAL                     ｜ 累计抛光面积（m²）
// [IN  ] rAreaLifeM2    : REAL                     ｜ 额定寿命面积（m²）
// [IN  ] rWarnPct       : REAL                     ｜ 预警阈值（%）
// [OUT ] rWearPct       : REAL                     ｜ 磨损度（%）
// [OUT ] rRemainM2      : REAL                     ｜ 剩余寿命面积（m²）
// [OUT ] bWarn          : BOOL                     ｜ 达到预警
// [OUT ] bExpired       : BOOL                     ｜ 已超寿命
// [LOC ] rLife          : REAL                     ｜ 寿命面积钳位
// 计算口径 / formula:
//   wear=done/life*100；remain=life-done；warn≥阈值；expired≥100%
// 调用示例 / usage:
//   r := FC_DL_CeramicPolishingHeadWear(rAreaDoneM2 := 120000.0, rAreaLifeM2 := 150000.0, rWarnPct := 90.0,
//                rWearPct => 80.0, rRemainM2 => 30000.0, bWarn => FALSE,
//                bExpired => FALSE);
//   // 已用 80%，剩余 30,000 m²，未到 90% 预警 → rWearPct=80.0；rRemainM2=30000.0；bWarn=FALSE；bExpired=FALSE
// 扫描周期 / scan:  每班一次；同一磨头跨规格使用时寿命面积应按硬度系数折算，不可直接累加
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CeramicPolishingHeadWear : BOOL
VAR_INPUT
    rAreaDoneM2    : REAL                      ;  // 累计抛光面积（m²） / 
    rAreaLifeM2    : REAL                      ;  // 额定寿命面积（m²） / 
    rWarnPct       : REAL                      ;  // 预警阈值（%） / 
END_VAR
VAR_OUTPUT
    rWearPct       : REAL                      ;  // 磨损度（%） / 
    rRemainM2      : REAL                      ;  // 剩余寿命面积（m²） / 
    bWarn          : BOOL                      ;  // 达到预警 / 
    bExpired       : BOOL                      ;  // 已超寿命 / 
END_VAR
VAR
    rLife          : REAL                      ;  // 寿命面积钳位 / 
END_VAR
VAR CONSTANT
    LIFE_MIN                  : REAL     := 1.0              ;  // 寿命面积下限 / min life
END_VAR
rLife := rAreaLifeM2;
IF rLife < LIFE_MIN THEN
    rLife := LIFE_MIN;
END_IF;
rWearPct := 100.0 * rAreaDoneM2 / rLife;
rRemainM2 := rLife - rAreaDoneM2;
IF rRemainM2 < 0.0 THEN
    rRemainM2 := 0.0;
END_IF;
bWarn := rWearPct >= rWarnPct;
bExpired := rWearPct >= 100.0;
END_FUNCTION
