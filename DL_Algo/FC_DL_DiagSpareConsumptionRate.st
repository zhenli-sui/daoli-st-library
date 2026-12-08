(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagSpareConsumptionRate
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   备件消耗速率与补货触发判定。
 *   年消耗量 / 平均库存 = 周转次数；安全库存 = 日均消耗 × 提前期 × 安全系数。
 *   触发补货条件：现库存 ≤ 安全库存 + 提前期内消耗。
 *   周转次数过低（<1）说明备件积压，占用资金；过高（>12）说明库存偏薄。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据备件库存管理通用模型（再订货点 = 日均消耗×提前期 + 安全库存）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 年消耗 0..100000；库存 0..100000；提前期 0..365 天；安全系数 1..3
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rAnnualUse         : REAL   ｜ 年消耗量 件/年
// [IN  ] rOnHand            : REAL   ｜ 现库存 件
// [IN  ] nLeadDays          : INT    ｜ 采购提前期 天
// [IN  ] rSafetyFactor      : REAL   ｜ 安全系数 1.0..3.0
// [OUT ] rDailyUse          : REAL   ｜ 日均消耗 件/天
// [OUT ] rTurns             : REAL   ｜ 年周转次数
// [OUT ] rReorderPoint      : REAL   ｜ 再订货点 件
// [OUT ] bReorder           : BOOL   ｜ 需触发补货
// [OUT ] nStockGrade        : INT    ｜ 0 正常/1 积压/2 偏薄
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: daily = annual/365；ROP = daily*lead*safety；turns = annual/onhand
// 调用示例 / usage:
//   bOk := FC_DL_DiagSpareConsumptionRate(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagSpareConsumptionRate : BOOL
VAR_INPUT
    rAnnualUse     : REAL   ;  // 年消耗量 件/年
    rOnHand        : REAL   ;  // 现库存 件
    nLeadDays      : INT    ;  // 采购提前期 天
    rSafetyFactor  : REAL   ;  // 安全系数 1.0..3.0

END_VAR
VAR_OUTPUT
    rDailyUse      : REAL   ;  // 日均消耗 件/天
    rTurns         : REAL   ;  // 年周转次数
    rReorderPoint  : REAL   ;  // 再订货点 件
    bReorder       : BOOL   ;  // 需触发补货
    nStockGrade    : INT    ;  // 0 正常/1 积压/2 偏薄
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR CONSTANT
    DL_DAYS_YEAR         : REAL   := 365.0      ;  // 每年天数
    DL_TURN_LOW          : REAL   := 1.0        ;  // 积压阈值 次/年
    DL_TURN_HIGH         : REAL   := 12.0       ;  // 偏薄阈值 次/年

END_VAR
    bOk := FALSE;
    rDailyUse := 0.0;
    rTurns := 0.0;
    rReorderPoint := 0.0;
    bReorder := FALSE;
    nStockGrade := 0;

    IF rAnnualUse < 0.0 THEN
        RETURN;
    END_IF;
    IF (nLeadDays < 0) OR (nLeadDays > 365) THEN
        RETURN;
    END_IF;
    IF (rSafetyFactor < 1.0) OR (rSafetyFactor > 3.0) THEN
        RETURN;
    END_IF;

    // 日均消耗：年用量摊到 365 天
    rDailyUse := rAnnualUse / DL_DAYS_YEAR;

    // 再订货点 = 提前期内消耗 × 安全系数
    rReorderPoint := rDailyUse * INT_TO_REAL(nLeadDays) * rSafetyFactor;

    // 周转次数需要库存非零；零库存直接判偏薄而不是除零
    IF rOnHand <= 0.0 THEN
        rTurns := 0.0;
        nStockGrade := 2;
        bReorder := TRUE;
        bOk := TRUE;
        FC_DL_DiagSpareConsumptionRate := bOk;
        RETURN;
    END_IF;

    rTurns := rAnnualUse / rOnHand;

    // 补货触发：现库存已低于再订货点
    IF rOnHand <= rReorderPoint THEN
        bReorder := TRUE;
    END_IF;

    // 库存健康度：周转过低积压，过高偏薄
    IF rTurns < DL_TURN_LOW THEN
        nStockGrade := 1;
    ELSIF rTurns > DL_TURN_HIGH THEN
        nStockGrade := 2;
    ELSE
        nStockGrade := 0;
    END_IF;

    bOk := TRUE;
    FC_DL_DiagSpareConsumptionRate := bOk;
END_FUNCTION
