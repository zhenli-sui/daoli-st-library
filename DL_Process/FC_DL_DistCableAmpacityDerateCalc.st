(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistCableAmpacityDerateCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（电缆载流降容）
 * 功能 (Function)       :
 *   电缆实际允许载流量的多因子降容：基准载流量 → 并列修正 → 环境温度修正 → 敷设方式修正
 *   → 土壤热阻修正，输出允许载流量与当前负载的利用率。
 *   现场最常见的过载误判就出在这里：按样本上的 100 A 选缆，六根并排穿管、40 degC 环境、
 *   埋在干土里，实际只能带 62 A，按 100 A 装保护就是不动作。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60364-5-52（载流量表与修正系数：
 *                         成组、环境温度、敷设方式、土壤热阻）、GB/T 16895.15（同标准国标版）、
 *                         GB 50217 电力工程电缆设计规范；修正系数取标准表值区间中值并留可调输入
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 基准载流量由调用方按样本/标准表给出（本件不含查表）；
 *                         所有修正系数为 0~1 的乘子，调用方可直接给标准表值；
 *                         输出利用率 > 1 即过载，但保护整定仍需按降容后的值反算
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   Iz = Ib × k_group × k_temp × k_install × k_soil
//   util% = Iload / Iz × 100
//   判据：util > 100 过载 ｜ > 80 注意（长期运行建议不超 80%）
// 调用示例 / usage:
//   rIz := FC_DL_DistCableAmpacityDerateCalc(rBaseA := 100.0, rLoadA := 78.0,
//           rKGroup := 0.70, rKTemp := 0.87, rKInstall := 0.95, rKSoil := 0.90,
//           rAllowedA => rA, rUtilPct => rU, bOverload => bOl, nLevel => nLv);
// 扫描周期 / 10 s（载流是热过程，秒级足够）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistCableAmpacityDerateCalc : REAL
VAR_INPUT
    rBaseA    : REAL;  // 基准载流量 [A]（样本或标准表，单根、标准条件）
    rLoadA    : REAL;  // 当前负载电流 [A]
    rKGroup   : REAL;  // 成组修正（多根并列/多层）
    rKTemp    : REAL;  // 环境温度修正
    rKInstall : REAL;  // 敷设方式修正（穿管/桥架/直埋）
    rKSoil    : REAL;  // 土壤热阻修正（仅直埋有效，空气敷设给 1.0）
END_VAR
VAR_OUTPUT
    rAllowedA  : REAL;  // 降容后允许载流量 [A]
    rUtilPct   : REAL;  // 利用率 [%]
    bOverload  : BOOL;  // TRUE = 利用率超过 100%
    nLevel     : INT;   // 0 正常 ｜ 1 注意(>80) ｜ 2 过载(>100)
END_VAR
VAR CONSTANT
    DL_100 : REAL := 100.0;
    DL_80  : REAL := 80.0;
    DL_EPS : REAL := 0.0001;
END_VAR
VAR
    rK : REAL;
END_VAR

// 段 1｜预置
rAllowedA := 0.0;
rUtilPct := 0.0;
bOverload := FALSE;
nLevel := 0;

IF rBaseA > DL_EPS THEN
    // 段 2｜逐级修正（任一系数为 0 视为数据缺，按 1.0 处理并靠 0 值保护兜底）
    rK := 1.0;
    IF rKGroup > DL_EPS THEN
        rK := rK * rKGroup;
    END_IF;
    IF rKTemp > DL_EPS THEN
        rK := rK * rKTemp;
    END_IF;
    IF rKInstall > DL_EPS THEN
        rK := rK * rKInstall;
    END_IF;
    IF rKSoil > DL_EPS THEN
        rK := rK * rKSoil;
    END_IF;
    rAllowedA := rBaseA * rK;

    // 段 3｜利用率与分级
    IF rAllowedA > DL_EPS THEN
        rUtilPct := rLoadA / rAllowedA * DL_100;
    END_IF;
    bOverload := rUtilPct > DL_100;
    IF bOverload THEN
        nLevel := 2;
    ELSIF rUtilPct > DL_80 THEN
        nLevel := 1;
    END_IF;
END_IF;

FC_DL_DistCableAmpacityDerateCalc := rAllowedA;
END_FUNCTION
