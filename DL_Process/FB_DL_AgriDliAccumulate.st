(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AgriDliAccumulate
 * 类型 (Type)           : FB（功能块，带状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业·光积分
 * 功能 (Function)       :
 *   日光积分（DLI）累积：把瞬时光子通量密度按时间积分成日累计量。
 *     DLI = Σ PPFD × Δt / 10⁶    [mol/(m²·d)]
 *   为什么必须用积分而不是取样平均：PPFD 在一天内从 0 到 1200 µmol 变化三个数量级，
 *   按 8:00/12:00/16:00 三点平均，阴天与晴天的 DLI 会算得几乎一样，补光决策全错。
 *   bReset 用于跨日清零（建议在当地日出时刻触发）；fPpfd 为负时按 0 计（夜间噪声）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 50363（节水灌溉工程技术规范）、SL 56（灌溉试验规范）、FAO Irrigation and Drainage Paper 56（ET0 与 Kc 作物系数）、GB/T 18621（温室通风降温设计）、NY/T 1451（温室环境参数）、GB/T 6970（谷物干燥机试验方法）、GB 50072（冷库设计标准）、NRC《Nutrient Requirements of Dairy Cattle》第 7 版（TMR 干物质与 NDF）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只累积，不控补光灯；Δt 由调用方按实际任务周期给
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPpfd         : REAL                     ｜ 瞬时光子通量密度 µmol/(m²·s)（0..2500）
// [IN  ] fDtS          : REAL                     ｜ 本周期时长 s（1..600）
// [IN  ] bReset        : BOOL                     ｜ 跨日清零
// [IN  ] fTargetDli    : REAL                     ｜ 目标 DLI mol/(m²·d)（0..60）
// [OUT ] fDli          : REAL                     ｜ 当日累计 DLI
// [OUT ] fPctTarget    : REAL                     ｜ 占目标比例 %
// [OUT ] bReached      : BOOL                     ｜ 已达目标
// 计算口径 / formula: DLI = Σ PPFD·Δt/1e6（mol/(m²·d)）
// 调用示例 / usage:
//   fbDli(fPpfd := fPpfdIn, fDtS := 60.0, bReset := bSunrise, fTargetDli := 20.0,
//          fDli => fD, fPctTarget => fP, bReached => bR);
//   // 600 µmol 持续 9 h → 600×32400/1e6 = 19.4 mol；对 20 目标达成 97 %
// 扫描周期 / scan:  每 1~5 min 调用一次；本块带状态，须保证周期稳定
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AgriDliAccumulate
VAR_INPUT
    fPpfd          : REAL;
    fDtS           : REAL;
    bReset         : BOOL;
    fTargetDli     : REAL;
END_VAR
VAR_OUTPUT
    fDli           : REAL;
    fPctTarget     : REAL;
    bReached       : BOOL;
END_VAR
VAR
    fAdd           : REAL;
    fP             : REAL;
END_VAR
// 段 1｜清零
IF bReset THEN
    fDli := 0.0;
END_IF;

// 段 2｜累积：µmol × s / 1e6 = mol/m²
fP := fPpfd;
IF fP < 0.0 THEN fP := 0.0; END_IF;
IF fP > 2500.0 THEN fP := 2500.0; END_IF;
IF fDtS > 0.0 THEN
    fAdd := fP * fDtS / 1000000.0;
    fDli := fDli + fAdd;
END_IF;

// 段 3｜目标完成度
IF fTargetDli > 0.0 THEN
    fPctTarget := fDli / fTargetDli * 100.0;
    bReached := fDli >= fTargetDli;
ELSE
    fPctTarget := 0.0;
    bReached := FALSE;
END_IF;
END_FUNCTION_BLOCK
