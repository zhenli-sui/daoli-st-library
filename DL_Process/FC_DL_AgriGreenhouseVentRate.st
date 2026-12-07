(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriGreenhouseVentRate
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业·换气率
 * 功能 (Function)       :
 *   温室机械通风换气次数与可带走显热功率。
 *     ACH = N × q / V                       [次/h]
 *     P显 = ρ·cp·Q·ΔT / 3600                [kW]，ρcp 取 1.2 kJ/(m³·K)
 *   为什么要把 ACH 与显热一起给：换气次数只说明“空气换了几遍”，真正决定降温能力的是
 *   流量×温差；同样的 ACH，在 30 ℃ 温差下带走的热量是 10 ℃ 时的 3 倍。
 *   ACH > 60 时置 bExcess：风机再多也压不住，应上湿帘或遮阳，而不是继续加风机。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 50363（节水灌溉工程技术规范）、SL 56（灌溉试验规范）、FAO Irrigation and Drainage Paper 56（ET0 与 Kc 作物系数）、GB/T 18621（温室通风降温设计）、NY/T 1451（温室环境参数）、GB/T 6970（谷物干燥机试验方法）、GB 50072（冷库设计标准）、NRC《Nutrient Requirements of Dairy Cattle》第 7 版（TMR 干物质与 NDF）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算通风能力，不启风机；参数越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nFans         : INT                      ｜ 风机台数（0..200）
// [IN  ] fFanM3h       : REAL                     ｜ 单机风量 m³/h（0..60000）
// [IN  ] fHouseVolM3   : REAL                     ｜ 温室容积 m³（10..200000）
// [IN  ] fDeltaTK      : REAL                     ｜ 室内外温差 K（0..30）
// [OUT ] fAch          : REAL                     ｜ 换气次数 次/h
// [OUT ] fFlowM3h      : REAL                     ｜ 总风量 m³/h
// [OUT ] fSensibleKw   : REAL                     ｜ 可带走显热 kW
// [OUT ] bExcess       : BOOL                     ｜ 换气次数超过 60
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: ACH = N·q/V；P = 1.2·Q·ΔT/3600
// 调用示例 / usage:
//   bOk := FC_DL_AgriGreenhouseVentRate(nFans := 8, fFanM3h := 40000.0,
//            fHouseVolM3 := 12000.0, fDeltaTK := 5.0, fAch => fA, fFlowM3h => fQ,
//            fSensibleKw => fP, bExcess => bE, bOk => bV);
//   // Q = 320000 m³/h；ACH = 26.7 次/h；P = 320000×1.2×5/3600 = 533 kW
// 扫描周期 / scan:  设计与日常校核时调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriGreenhouseVentRate : BOOL
VAR_INPUT
    nFans          : INT;
    fFanM3h        : REAL;
    fHouseVolM3    : REAL;
    fDeltaTK       : REAL;
END_VAR
VAR_OUTPUT
    fAch           : REAL;
    fFlowM3h       : REAL;
    fSensibleKw    : REAL;
    bExcess        : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fN             : REAL;
END_VAR
bOk := FALSE; fAch := 0.0; fFlowM3h := 0.0; fSensibleKw := 0.0; bExcess := FALSE;
IF (nFans < 0) OR (nFans > 200) OR (fFanM3h < 0.0) OR (fHouseVolM3 <= 0.0) THEN
    FC_DL_AgriGreenhouseVentRate := FALSE;
    RETURN;
END_IF;
IF (fDeltaTK < 0.0) OR (fDeltaTK > 30.0) THEN
    FC_DL_AgriGreenhouseVentRate := FALSE;
    RETURN;
END_IF;

// 段 1｜总风量与换气次数
fN := INT_TO_REAL(nFans);
fFlowM3h := fN * fFanM3h;
fAch := fFlowM3h / fHouseVolM3;

// 段 2｜显热：ρcp 取 1.2 kJ/(m³·K)，J/s → kW 除 3600
fSensibleKw := (1.2 * fFlowM3h * fDeltaTK) / 3600.0;

bExcess := fAch > 60.0;
bOk := TRUE;
FC_DL_AgriGreenhouseVentRate := bOk;
END_FUNCTION
