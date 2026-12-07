(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriSubstrateWaterContent
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业·基质含水率
 * 功能 (Function)       :
 *   无土栽培基质体积含水率、相对可用水与亏缺量（称重法）。
 *     θv = (m湿 − m干)/(ρw × V) × 100     [%vol]
 *     RAW% = (θv − θwp)/(θfc − θwp) × 100
 *     亏缺 = (θfc − θv)/100 × V           [L]
 *   为什么用称重法而不是介电探头：椰糠与岩棉的介电常数标定漂移大，且高 EC 时读数偏低；
 *   称重（吊挂式称重传感器）是唯一能同时给出“总量”和“亏缺”的方法。
 *   RAW% 低于 60 置 bIrrigate，这是灌溉决策的常用起点，按品种可整定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 50363（节水灌溉工程技术规范）、SL 56（灌溉试验规范）、FAO Irrigation and Drainage Paper 56（ET0 与 Kc 作物系数）、GB/T 18621（温室通风降温设计）、NY/T 1451（温室环境参数）、GB/T 6970（谷物干燥机试验方法）、GB 50072（冷库设计标准）、NRC《Nutrient Requirements of Dairy Cattle》第 7 版（TMR 干物质与 NDF）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算含水量，不启阀；体积或质量非正时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMassWetKg    : REAL                     ｜ 当前湿重 kg（0.1..500）
// [IN  ] fMassDryKg    : REAL                     ｜ 基质干重 kg（0.1..500）
// [IN  ] fVolL         : REAL                     ｜ 基质体积 L（1..500）
// [IN  ] fThetaFcPct   : REAL                     ｜ 田间持水率 %vol（20..90）
// [IN  ] fThetaWpPct   : REAL                     ｜ 凋萎点 %vol（5..50）
// [OUT ] fThetaVpct    : REAL                     ｜ 当前体积含水率 %vol
// [OUT ] fRawPct       : REAL                     ｜ 相对可用水 %
// [OUT ] fDeficitL     : REAL                     ｜ 距持水的亏缺量 L
// [OUT ] bIrrigate     : BOOL                     ｜ RAW 低于 60%，应灌溉
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: θv = (m湿−m干)/(ρw·V)·100；RAW% = (θv−θwp)/(θfc−θwp)·100
// 调用示例 / usage:
//   bOk := FC_DL_AgriSubstrateWaterContent(fMassWetKg := 62.0, fMassDryKg := 28.0,
//            fVolL := 60.0, fThetaFcPct := 65.0, fThetaWpPct := 25.0, fThetaVpct => fT,
//            fRawPct => fR, fDeficitL => fD, bIrrigate => bI, bOk => bV);
//   // θv = 34/60×100 = 56.7 %vol；RAW = (56.7−25)/(65−25) = 79.2 %；亏缺 5.0 L
// 扫描周期 / scan:  每次灌溉决策前（典型 10~30 min）计算一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriSubstrateWaterContent : BOOL
VAR_INPUT
    fMassWetKg     : REAL;
    fMassDryKg     : REAL;
    fVolL          : REAL;
    fThetaFcPct    : REAL;
    fThetaWpPct    : REAL;
END_VAR
VAR_OUTPUT
    fThetaVpct     : REAL;
    fRawPct        : REAL;
    fDeficitL      : REAL;
    bIrrigate      : BOOL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; fThetaVpct := 0.0; fRawPct := 0.0; fDeficitL := 0.0; bIrrigate := FALSE;
IF (fMassWetKg <= 0.0) OR (fMassDryKg <= 0.0) OR (fVolL <= 0.0) THEN
    FC_DL_AgriSubstrateWaterContent := FALSE;
    RETURN;
END_IF;
IF (fMassWetKg <= fMassDryKg) OR (fThetaFcPct <= fThetaWpPct) THEN
    // 湿重不大于干重，或持水率不高于凋萎点，均为参数错
    FC_DL_AgriSubstrateWaterContent := FALSE;
    RETURN;
END_IF;

// 段 1｜体积含水率：1 kg 水 = 1 L
fThetaVpct := (fMassWetKg - fMassDryKg) / fVolL * 100.0;

// 段 2｜相对可用水（钳到 0..120，超持水说明称重有偏）
fRawPct := (fThetaVpct - fThetaWpPct) / (fThetaFcPct - fThetaWpPct) * 100.0;
IF fRawPct > 120.0 THEN fRawPct := 120.0; END_IF;
IF fRawPct < 0.0 THEN fRawPct := 0.0; END_IF;

// 段 3｜亏缺量
fDeficitL := (fThetaFcPct - fThetaVpct) / 100.0 * fVolL;
IF fDeficitL < 0.0 THEN fDeficitL := 0.0; END_IF;

bIrrigate := fRawPct < 60.0;
bOk := TRUE;
FC_DL_AgriSubstrateWaterContent := bOk;
END_FUNCTION
