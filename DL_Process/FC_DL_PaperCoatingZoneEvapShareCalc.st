(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperCoatingZoneEvapShareCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（涂布与整饰 / 分区干燥）
 * 功能 (Function)       : 多分区干燥段的蒸发量分摊。总蒸发量由物料平衡定死，但
 *                         各区实际承担多少，决定了"哪一区先干"——第一区干得太快
 *                         会形成表面结皮（胶乳迁移到表面，印刷起泡、掉粉），
 *                         最后一区干不透则卷取后粘连。所以分区温度曲线是涂布机
 *                         最重要的工艺配方之一，而现场往往只有"各区温度"这一个
 *                         可观测量，缺少"各区蒸发了多少"。
 *                         本件用传质驱动近似分摊：单区蒸发能力正比于（热风温度 −
 *                         纸幅表面温度）× 风速，即温度势与对流强度之积；四个分区
 *                         归一化后即为分摊比例。这个模型不含物料含水率反馈，
 *                         所以是"能力分摊"而非"实际分摊"——用途是配方评审与
 *                         温度曲线调整的快速预演，不用于能耗结算。
 *                         首区占比超 45% 判为曲线过陡：这是结皮的高发工况，属于
 *                         工艺告警而不是数值越界，故给 1 级不判非法。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《涂布加工纸》干燥曲线与
 *                         胶乳迁移（binder migration）机理；四分区能力分摊为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 温度 °C，风速 m/s，分摊 %（四区合计 100）。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rEvapKgH     : REAL ｜ 总蒸发量 kg/h（上游物料平衡给出）
// [IN   ] rWebTempC    : REAL ｜ 纸幅入干燥段表面温度 °C
// [IN   ] rZone1TempC  : REAL ｜ 1 区热风温度 °C
// [IN   ] rZone2TempC  : REAL ｜ 2 区热风温度 °C
// [IN   ] rZone3TempC  : REAL ｜ 3 区热风温度 °C
// [IN   ] rZone4TempC  : REAL ｜ 4 区热风温度 °C
// [IN   ] rNozzleVelMps: REAL ｜ 喷嘴风速 m/s（各区风量平衡时取平均值）
// [OUT  ] rShare1Pct   : REAL ｜ 1 区分摊 %
// [OUT  ] rShare2Pct   : REAL ｜ 2 区分摊 %
// [OUT  ] rShare3Pct   : REAL ｜ 3 区分摊 %
// [OUT  ] rShare4Pct   : REAL ｜ 4 区分摊 %
// [OUT  ] nFirstZone   : INT  ｜ 分摊最大的区号（1~4）
// [OUT  ] nLevel       : INT  ｜ 0 曲线平顺 1 首区过陡 2 入参非法
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 最大区分摊 % : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   权重i = max(0, 区温i − 纸幅温度) × 风速
//   分摊i% = 权重i / Σ权重 × 100
// 调用示例 / usage:
//   rS := FC_DL_PaperCoatingZoneEvapShareCalc(rEvapKgH := 820.0, rWebTempC := 45.0,
//           rZone1TempC := 150.0, rZone2TempC := 140.0, rZone3TempC := 125.0,
//           rZone4TempC := 110.0, rNozzleVelMps := 18.0,
//           rShare1Pct => rS1, rShare2Pct => rS2, rShare3Pct => rS3, rShare4Pct => rS4,
//           nFirstZone => nFz, nLevel => nLv, bBad => bB);
// 扫描周期 / 慢周期（30~60 s；配方评审量，无需快刷）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  四分区固定展开，未用可变长数组
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperCoatingZoneEvapShareCalc : REAL
VAR_INPUT
    rEvapKgH      : REAL;   // 总蒸发 [kg/h] / Total evaporation [kg/h]
    rWebTempC     : REAL;   // 纸幅温度 [C] / Web temperature [C]
    rZone1TempC   : REAL;   // 1 区风温 [C] / Zone 1 air temperature [C]
    rZone2TempC   : REAL;   // 2 区风温 [C] / Zone 2 air temperature [C]
    rZone3TempC   : REAL;   // 3 区风温 [C] / Zone 3 air temperature [C]
    rZone4TempC   : REAL;   // 4 区风温 [C] / Zone 4 air temperature [C]
    rNozzleVelMps : REAL;   // 喷嘴风速 [m/s] / Nozzle air velocity [m/s]
END_VAR
VAR_OUTPUT
    rShare1Pct : REAL;   // 1 区分摊 [%] / Zone 1 share [%]
    rShare2Pct : REAL;   // 2 区分摊 [%] / Zone 2 share [%]
    rShare3Pct : REAL;   // 3 区分摊 [%] / Zone 3 share [%]
    rShare4Pct : REAL;   // 4 区分摊 [%] / Zone 4 share [%]
    nFirstZone : INT;    // 最大分区 / Dominant zone
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 非法 / Bad
END_VAR
VAR
    rW1     : REAL;   // 1 区权重 [-] / Zone 1 weight
    rW2     : REAL;   // 2 区权重 [-] / Zone 2 weight
    rW3     : REAL;   // 3 区权重 [-] / Zone 3 weight
    rW4     : REAL;   // 4 区权重 [-] / Zone 4 weight
    rWSum   : REAL;   // 权重合计 [-] / Weight sum
    rMax    : REAL;   // 最大份额 [%] / Max share [%]
    rDT     : REAL;   // 温度势 [K] / Temperature potential
END_VAR
VAR CONSTANT
    DL_BIG    : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS    : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_STEEP  : REAL := 45.0;     // 首区过陡阈值 [%] / Steep first-zone limit
    DL_SUM_TOL: REAL := 0.05;     // 合计校核容差 [%] / Sum check tolerance
END_VAR

// 段 1｜预置
FC_DL_PaperCoatingZoneEvapShareCalc := -1.0;
rShare1Pct := 0.0;
rShare2Pct := 0.0;
rShare3Pct := 0.0;
rShare4Pct := 0.0;
nFirstZone := 0;
nLevel := 0;
bBad := FALSE;
rW1 := 0.0;
rW2 := 0.0;
rW3 := 0.0;
rW4 := 0.0;
rWSum := 0.0;
rMax := 0.0;
rDT := 0.0;

// 段 2｜非有限拦截
IF NOT (rEvapKgH > -DL_BIG AND rEvapKgH < DL_BIG)
   OR NOT (rWebTempC > -DL_BIG AND rWebTempC < DL_BIG)
   OR NOT (rZone1TempC > -DL_BIG AND rZone1TempC < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rZone2TempC > -DL_BIG AND rZone2TempC < DL_BIG)
   OR NOT (rZone3TempC > -DL_BIG AND rZone3TempC < DL_BIG)
   OR NOT (rZone4TempC > -DL_BIG AND rZone4TempC < DL_BIG)
   OR NOT (rNozzleVelMps > -DL_BIG AND rNozzleVelMps < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸：风速必须为正（风机关闭时无法分摊），蒸发量非负
IF (rNozzleVelMps <= DL_EPS) OR (rEvapKgH < 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜逐区权重：温度势为负时该区无蒸发能力，权重归零（不取绝对值）
rDT := rZone1TempC - rWebTempC;
IF rDT > 0.0 THEN
    rW1 := rDT * rNozzleVelMps;
END_IF;
rDT := rZone2TempC - rWebTempC;
IF rDT > 0.0 THEN
    rW2 := rDT * rNozzleVelMps;
END_IF;
rDT := rZone3TempC - rWebTempC;
IF rDT > 0.0 THEN
    rW3 := rDT * rNozzleVelMps;
END_IF;
rDT := rZone4TempC - rWebTempC;
IF rDT > 0.0 THEN
    rW4 := rDT * rNozzleVelMps;
END_IF;
rWSum := rW1 + rW2 + rW3 + rW4;
IF rWSum <= DL_EPS THEN
    bBad := TRUE;   // 四区风温都不高于纸幅，干燥段等于没开
    nLevel := 2;
    RETURN;
END_IF;

// 段 5｜归一化分摊
rShare1Pct := rW1 / rWSum * 100.0;
rShare2Pct := rW2 / rWSum * 100.0;
rShare3Pct := rW3 / rWSum * 100.0;
rShare4Pct := rW4 / rWSum * 100.0;

// 段 6｜最大区定位（顺序扫描，严格大于才更新，避免并列时取到后区）
nFirstZone := 1;
rMax := rShare1Pct;
IF rShare2Pct > rMax THEN
    rMax := rShare2Pct;
    nFirstZone := 2;
END_IF;
IF rShare3Pct > rMax THEN
    rMax := rShare3Pct;
    nFirstZone := 3;
END_IF;
IF rShare4Pct > rMax THEN
    rMax := rShare4Pct;
    nFirstZone := 4;
END_IF;

// 段 7｜曲线陡度告警：首区（1 区）占比过高易致表面结皮与胶乳迁移
IF rShare1Pct > DL_STEEP THEN
    nLevel := 1;
END_IF;

FC_DL_PaperCoatingZoneEvapShareCalc := rMax;
END_FUNCTION
