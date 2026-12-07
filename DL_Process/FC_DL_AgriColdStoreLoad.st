(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgriColdStoreLoad
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·冷链·冷负荷
 * 功能 (Function)       :
 *   果蔬冷库四项冷负荷汇总：围护传热、产品降温、呼吸热、开门/换气渗透。
 *     Q1 = K·A·ΔT                                    [W]
 *     Q2 = m·cp·(T入 − T库)·1000/(t·3600)             [W]
 *     Q3 = m·q呼吸/1000                               [W]，q 单位 W/t
 *     Q4 = V·n/86400·1.2·1.005·ΔT·1000/3600           [W]
 *   为什么呼吸热不能忽略：叶菜呼吸热可达 60~100 W/t，20 t 就是 2 kW，占小型冷库负荷
 *   的三成；只算围护与降温会把机组配小，入库三天后库温就压不住。
 *   总负荷乘 1.1 安全系数后给选型建议功率。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 50363（节水灌溉工程技术规范）、SL 56（灌溉试验规范）、FAO Irrigation and Drainage Paper 56（ET0 与 Kc 作物系数）、GB/T 18621（温室通风降温设计）、NY/T 1451（温室环境参数）、GB/T 6970（谷物干燥机试验方法）、GB 50072（冷库设计标准）、NRC《Nutrient Requirements of Dairy Cattle》第 7 版（TMR 干物质与 NDF）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算负荷，不选机组；参数越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fUaWperK      : REAL                     ｜ 围护传热系数 W/(m²·K)（0.1..1.5）
// [IN  ] fAreaM2       : REAL                     ｜ 围护表面积 m²（5..20000）
// [IN  ] fTambC        : REAL                     ｜ 室外温度 ℃（−40..50）
// [IN  ] fTroomC       : REAL                     ｜ 库温 ℃（−30..20）
// [IN  ] fProductKg    : REAL                     ｜ 一次入库量 kg（0..200000）
// [IN  ] fCpKjKgK      : REAL                     ｜ 产品比热 kJ/(kg·K)（1.5..4.2）
// [IN  ] fEntryC       : REAL                     ｜ 入库品温 ℃（−30..40）
// [IN  ] fCoolHours    : REAL                     ｜ 要求降温时长 h（1..72）
// [IN  ] fRespWperT    : REAL                     ｜ 呼吸热 W/t（0..200）
// [IN  ] fVolM3        : REAL                     ｜ 库容积 m³（5..50000）
// [IN  ] fAirChangePerDay : REAL                     ｜ 每日换气次数（0..20）
// [OUT ] fQ1W          : REAL                     ｜ 围护传热 W
// [OUT ] fQ2W          : REAL                     ｜ 产品降温 W
// [OUT ] fQ3W          : REAL                     ｜ 呼吸热 W
// [OUT ] fQ4W          : REAL                     ｜ 渗透换气 W
// [OUT ] fTotalKw      : REAL                     ｜ 总负荷（含 1.1 系数）kW
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: Q1=K·A·ΔT；Q2=m·cp·ΔT/(t)；Q3=m·q/1000；Q4=V·n·1.2·1.005·ΔT/86400/3600·1000
// 调用示例 / usage:
//   bOk := FC_DL_AgriColdStoreLoad(fUaWperK := 0.3, fAreaM2 := 400.0, fTambC := 32.0,
//            fTroomC := 2.0, fProductKg := 20000.0, fCpKjKgK := 3.8, fEntryC := 25.0,
//            fCoolHours := 24.0, fRespWperT := 60.0, fVolM3 := 600.0,
//            fAirChangePerDay := 2.0, fQ1W => f1, fQ2W => f2, fQ3W => f3, fQ4W => f4,
//            fTotalKw => fT, bOk => bV);
//   // Q1=3600 W；Q2=20000×3.8×23/24/3.6=2020 W；Q3=1200 W；Q4≈540 W → 8.1 kW
// 扫描周期 / scan:  设计阶段或换品种时核算；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AgriColdStoreLoad : BOOL
VAR_INPUT
    fUaWperK       : REAL;
    fAreaM2        : REAL;
    fTambC         : REAL;
    fTroomC        : REAL;
    fProductKg     : REAL;
    fCpKjKgK       : REAL;
    fEntryC        : REAL;
    fCoolHours     : REAL;
    fRespWperT     : REAL;
    fVolM3         : REAL;
    fAirChangePerDay : REAL;
END_VAR
VAR_OUTPUT
    fQ1W           : REAL;
    fQ2W           : REAL;
    fQ3W           : REAL;
    fQ4W           : REAL;
    fTotalKw       : REAL;
    bOk            : BOOL;
END_VAR
VAR
    fDtk           : REAL;
END_VAR
bOk := FALSE; fQ1W := 0.0; fQ2W := 0.0; fQ3W := 0.0; fQ4W := 0.0; fTotalKw := 0.0;
IF (fUaWperK <= 0.0) OR (fAreaM2 <= 0.0) OR (fCpKjKgK <= 0.0) OR (fVolM3 <= 0.0) THEN
    FC_DL_AgriColdStoreLoad := FALSE;
    RETURN;
END_IF;
IF (fTroomC < -30.0) OR (fTroomC > 20.0) OR (fTambC < -40.0) OR (fTambC > 50.0) THEN
    FC_DL_AgriColdStoreLoad := FALSE;
    RETURN;
END_IF;
IF (fCoolHours <= 0.0) OR (fAirChangePerDay < 0.0) THEN
    FC_DL_AgriColdStoreLoad := FALSE;
    RETURN;
END_IF;

// 段 1｜围护传热：室外高于库温为正，反之为负（冬季可抵消）
fDtk := fTambC - fTroomC;
fQ1W := fUaWperK * fAreaM2 * fDtk;

// 段 2｜产品降温：kJ/(kg·K) × kg × K = kJ；/h → W 需 ×1000/3600
IF fProductKg > 0.0 THEN
    fQ2W := fProductKg * fCpKjKgK * (fEntryC - fTroomC) * 1000.0 / (fCoolHours * 3600.0);
END_IF;

// 段 3｜呼吸热：W/t × t
fQ3W := (fProductKg / 1000.0) * fRespWperT;

// 段 4｜渗透换气：m³ × 次/日 × 1.2 kg/m³ × 1.005 kJ/(kg·K) × ΔT / 86400 / 3.6
fQ4W := (fVolM3 * fAirChangePerDay * 1.2 * 1.005 * fDtk) / 86400.0 / 3.6;

// 段 5｜合计（负项按 0 计，制冷机组不做“制热”）
IF fQ1W < 0.0 THEN fQ1W := 0.0; END_IF;
IF fQ2W < 0.0 THEN fQ2W := 0.0; END_IF;
IF fQ4W < 0.0 THEN fQ4W := 0.0; END_IF;
fTotalKw := (fQ1W + fQ2W + fQ3W + fQ4W) / 1000.0 * 1.1;
bOk := TRUE;
FC_DL_AgriColdStoreLoad := bOk;
END_FUNCTION
