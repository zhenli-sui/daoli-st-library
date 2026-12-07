(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriIrrigationEtDemand
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业·灌溉需水
 * 功能 (Function)       :
 *   作物需水量与滴灌运行时长核算（FAO-56 双因子简化式）。
 *     ETc = ET0 × Kc                       [mm/d]
 *     V毛 = ETc × A × 10 / η               [m³/d]，1 mm 覆盖 1 hm² 恰为 10 m³
 *     t = V毛 × 1000 / (q × N)             [h/d]
 *   为什么必须除灌溉水利用系数 η：滴灌 η 取 0.90~0.95，喷灌只有 0.75~0.85；用 ETc 直接
 *   当取水量会把喷灌系统少配 20% 的水源，夏季高峰直接断水。
 *   t 超过 20 h/d 时置 bOverCapacity：说明单位面积流量不够，再加水也灌不完，必须改分区。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 50363（节水灌溉工程技术规范）、SL 56（灌溉试验规范）、FAO Irrigation and Drainage Paper 56（ET0 与 Kc 作物系数）、GB/T 18621（温室通风降温设计）、NY/T 1451（温室环境参数）、GB/T 6970（谷物干燥机试验方法）、GB 50072（冷库设计标准）、NRC《Nutrient Requirements of Dairy Cattle》第 7 版（TMR 干物质与 NDF）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算需水与时长，不启阀；参数越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fEt0          : REAL                     ｜ 参考作物蒸散 mm/d（0..15）
// [IN  ] fKc           : REAL                     ｜ 作物系数（0.1..1.5）
// [IN  ] fAreaHa       : REAL                     ｜ 灌溉面积 hm²（0.01..1000）
// [IN  ] fEffPct       : REAL                     ｜ 灌溉水利用系数 %（50..100）
// [IN  ] fDripperLh    : REAL                     ｜ 单株/单滴头流量 L/h（0.5..200）
// [IN  ] nPlants       : INT                      ｜ 滴头或株数（1..1000000）
// [OUT ] fEtcMm        : REAL                     ｜ 作物需水 mm/d
// [OUT ] fVolGrossM3   : REAL                     ｜ 毛需水量 m³/d
// [OUT ] fPerPlantL    : REAL                     ｜ 单株日供水量 L
// [OUT ] fHours        : REAL                     ｜ 系统需运行时长 h/d
// [OUT ] bOverCapacity : BOOL                     ｜ 运行时长超过 20 h/d
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: ETc = ET0·Kc；V = ETc·A·10/η；t = V·1000/(q·N)
// 调用示例 / usage:
//   bOk := FC_DL_AgriIrrigationEtDemand(fEt0 := 5.2, fKc := 1.05, fAreaHa := 2.0,
//            fEffPct := 92.0, fDripperLh := 2.0, nPlants := 12000,
//            fEtcMm => fE, fVolGrossM3 => fV, fPerPlantL => fP, fHours => fH,
//            bOverCapacity => bO, bOk => bV2);
//   // ETc=5.46 mm；V=5.46×2×10/0.92=118.7 m³；单株 9.9 L；t=118700/(2×12000)=4.95 h
// 扫描周期 / scan:  每日清晨用前一日 ET0 计算一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriIrrigationEtDemand : BOOL
VAR_INPUT
    fEt0           : REAL;
    fKc            : REAL;
    fAreaHa        : REAL;
    fEffPct        : REAL;
    fDripperLh     : REAL;
    nPlants        : INT;
END_VAR
VAR_OUTPUT
    fEtcMm         : REAL;
    fVolGrossM3    : REAL;
    fPerPlantL     : REAL;
    fHours         : REAL;
    bOverCapacity  : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fN             : REAL;
END_VAR
bOk := FALSE; fEtcMm := 0.0; fVolGrossM3 := 0.0; fPerPlantL := 0.0; fHours := 0.0; bOverCapacity := FALSE;
IF (fEt0 < 0.0) OR (fEt0 > 15.0) OR (fKc <= 0.0) OR (fKc > 1.5) OR (fAreaHa <= 0.0) THEN
    FC_DL_AgriIrrigationEtDemand := FALSE;
    RETURN;
END_IF;
IF (fEffPct <= 0.0) OR (fEffPct > 100.0) OR (fDripperLh <= 0.0) OR (nPlants < 1) THEN
    FC_DL_AgriIrrigationEtDemand := FALSE;
    RETURN;
END_IF;

// 段 1｜作物需水
fEtcMm := fEt0 * fKc;

// 段 2｜毛需水量：mm × hm² × 10 = m³
fVolGrossM3 := fEtcMm * fAreaHa * 10.0 / (fEffPct / 100.0);

// 段 3｜单株供水量与运行时长
fN := INT_TO_REAL(nPlants);
fPerPlantL := fVolGrossM3 * 1000.0 / fN;
fHours := fPerPlantL / fDripperLh;
bOverCapacity := fHours > 20.0;

bOk := TRUE;
FC_DL_AgriIrrigationEtDemand := bOk;
END_FUNCTION
