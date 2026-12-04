(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineHoistRopeSafetyFactor
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山提升
 * 功能 (Function)       :
 *   提升钢丝绳安全系数校核：破断拉力之和 ÷ 最大静张力（含绳自重）。
 *   ① 最大静张力必须计入「悬挂钢丝绳自重」：800 m 深井、4 根 φ32 绳的自重
 *      常达载荷的 25~40%，漏掉会让安全系数虚高 30%，是最典型的漏项；
 *   ② 提人与提物门限不同（提人 9.0、提物 6.5，混合提升取 9.0），
 *      因此必须显式传 bManRiding，不能只比 6.5；
 *   ③ 多绳摩擦提升要按「全部绳同时承载」计，破断拉力乘根数；但若为
 *      平衡尾绳结构，尾绳重量抵消部分静张力，本件以 rTailWeightKg 传入，
 *      不传则按 0 处理（安全侧）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《煤矿安全规程》(2016)
 *                         第 400~408 条（提升钢丝绳安全系数与悬挂要求）；
 *                         GB 8918 重要用途钢丝绳；《矿井提升设备》第 3 章张力计算
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 力 kN、质量 kg、线密度 kg/m、深度 m
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rBreakKN     : REAL ｜ 单根绳最小破断拉力 kN（按 GB 8918 整绳破断）
// [IN ] nRopeCount   : INT  ｜ 承载绳根数（多绳摩擦提升 4/6）
// [IN ] rPayloadKg   : REAL ｜ 有效载荷 kg（人+车 或 矿车+矸石）
// [IN ] rConveyKg    : REAL ｜ 容器自重 kg（罐笼/箕斗）
// [IN ] rRopeKgPerM  : REAL ｜ 单根绳线密度 kg/m
// [IN ] rDepthM      : REAL ｜ 提升高度 m
// [IN ] rTailKg      : REAL ｜ 尾绳总重 kg（平衡绳，可填 0）
// [IN ] bManRiding   : BOOL ｜ 是否提人（门限 9.0）
// [OUT] rStaticKN    : REAL ｜ 最大静张力 kN
// [OUT] rRopeWeightKg: REAL ｜ 悬挂绳总重 kg
// [OUT] rSafetyFactor: REAL ｜ 安全系数
// [OUT] rLimit       : REAL ｜ 适用门限
// [OUT] bPass        : BOOL ｜ 是否合格
// [OUT] bBad         : BOOL ｜ 入参非法
// [RET] 可用         : BOOL（非 bBad）
// 计算口径 / formula: T = (payload+conv+rope*n - tail)*g/1000；SF = n*Fbreak/T
// 调用示例 / usage:
//   bOk := FC_DL_MineHoistRopeSafetyFactor(rBreakKN := 608.0, nRopeCount := 4,
//            rPayloadKg := 12000.0, rConveyKg := 8500.0, rRopeKgPerM := 3.68,
//            rDepthM := 620.0, rTailKg := 0.0, bManRiding := TRUE,
//            rStaticKN => rT, rRopeWeightKg => rW, rSafetyFactor => rSf,
//            rLimit => rLim, bPass => bP, bBad => bB);
// 扫描周期 / scan:  换绳/改提升制度时算一次；每班点检可复核
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MineHoistRopeSafetyFactor : BOOL
VAR_INPUT
    rBreakKN    : REAL;   // 单绳破断拉力 / Single rope breaking force
    nRopeCount  : INT;    // 绳根数 / Rope count
    rPayloadKg  : REAL;   // 有效载荷 / Payload
    rConveyKg   : REAL;   // 容器自重 / Conveyance mass
    rRopeKgPerM : REAL;   // 线密度 / Linear density
    rDepthM     : REAL;   // 提升高度 / Hoisting depth
    rTailKg     : REAL;   // 尾绳总重 / Tail rope mass
    bManRiding  : BOOL;   // 提人 / Man riding
END_VAR
VAR_OUTPUT
    rStaticKN     : REAL;   // 静张力 / Static tension
    rRopeWeightKg : REAL;   // 绳总重 / Total rope mass
    rSafetyFactor : REAL;   // 安全系数 / Safety factor
    rLimit        : REAL;   // 门限 / Limit
    bPass         : BOOL;   // 合格 / Pass
    bBad          : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rTotalKg : REAL;        // 总悬挂质量 / Total suspended mass
    rG       : REAL;        // 重力加速度 / Gravity
END_VAR
VAR CONSTANT
    DL_G          : REAL := 9.81;   // m/s²
    DL_LIMIT_MAN  : REAL := 9.0;    // 提人门限
    DL_LIMIT_GOOD : REAL := 6.5;    // 提物门限
    DL_KN         : REAL := 1000.0; // N → kN
END_VAR

FC_DL_MineHoistRopeSafetyFactor := FALSE;
rStaticKN := 0.0; rRopeWeightKg := 0.0; rSafetyFactor := 0.0; rLimit := 0.0;
bPass := FALSE; bBad := FALSE;
rG := DL_G;

// 段 1｜入参校验
IF (rBreakKN <= 0.0) OR (nRopeCount < 1) OR (rPayloadKg < 0.0) OR
   (rConveyKg <= 0.0) OR (rRopeKgPerM <= 0.0) OR (rDepthM <= 0.0) OR
   (rTailKg < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜悬挂绳总重（漏这项是安全系数虚高的首因）
rRopeWeightKg := rRopeKgPerM * rDepthM * INT_TO_REAL(nRopeCount);

// 段 3｜总悬挂质量：尾绳抵消部分静张力
rTotalKg := rPayloadKg + rConveyKg + rRopeWeightKg - rTailKg;
IF rTotalKg <= 0.0 THEN
    bBad := TRUE;    // 尾绳重量给错（大于总重），拒算
    RETURN;
END_IF;

// 段 4｜静张力与安全系数
rStaticKN := rTotalKg * rG / DL_KN;
rSafetyFactor := INT_TO_REAL(nRopeCount) * rBreakKN / rStaticKN;

// 段 5｜门限：提人优先取 9.0
IF bManRiding THEN
    rLimit := DL_LIMIT_MAN;
ELSE
    rLimit := DL_LIMIT_GOOD;
END_IF;

bPass := (rSafetyFactor >= rLimit);
FC_DL_MineHoistRopeSafetyFactor := TRUE;
END_FUNCTION
