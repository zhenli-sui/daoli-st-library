(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperStockDilutionWater
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（上浆稀释配比）
 * 功能 (Function)       : 上浆浓度稀释配比核算。浓浆按 C入→C出 稀释所需加水量按
 *                         固形物守恒求：Qr = Q·(C入/C出 − 1)。目标浓度高于来浆浓度
 *                         时物理上不可稀释（只能浓缩），必须报非法而不是给负水量。
 *                         同时给出稀释后总流量，供冲浆泵与除砂器选型。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《制浆造纸手册》第三册浆料
 *                         制备章固形物平衡与冲浆泵配比口径；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 浓度百分数，流量 L/min；水量与总流量 L/min。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rStockLpm     : REAL ｜ 浓浆流量 L/min
// [IN   ] rConsInPct    : REAL ｜ 来浆浓度 %
// [IN   ] rTargetConsPct: REAL ｜ 目标上浆浓度 %
// [IN   ] rTolPct       : REAL ｜ 目标浓度允差 %
// [OUT  ] rDilLpm       : REAL ｜ 需加白水量 L/min
// [OUT  ] rTotalLpm     : REAL ｜ 稀释后总流量 L/min
// [OUT  ] rMixRatio     : REAL ｜ 稀释比（水/浆）[-]
// [OUT  ] nLevel        : INT  ｜ 0 正常 1 浓度偏高 2 浓度严重偏高
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 加水量       : REAL ｜ L/min，非法时返回 -1.0
// 计算口径 / formula: 固形物守恒 Q·C入 = (Q+Qr)·C出 → Qr = Q·(C入/C出 − 1)
// 调用示例 / usage:
//   rW := FC_DL_PaperStockDilutionWater(rStockLpm := 1200.0, rConsInPct := 3.8,
//           rTargetConsPct := 0.9, rTolPct := 0.05,
//           rDilLpm => rW, rTotalLpm => rT, rMixRatio => rM, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  200 ms 周期（随来浆浓度与目标浓度刷新）
// 运行环境 / env:   IEC 61131-3 标准 ST；白水与浆料密度按 1.0 kg/L 近似，不计纤维体积
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperStockDilutionWater : REAL
VAR_INPUT
    rStockLpm      : REAL;   // 浓浆流量 [L/min] / Thick stock flow [L/min]
    rConsInPct     : REAL;   // 来浆浓度 [%] / Inlet consistency [%]
    rTargetConsPct : REAL;   // 目标浓度 [%] / Target consistency [%]
    rTolPct        : REAL;   // 允差 [%] / Tolerance [%]
END_VAR
VAR_OUTPUT
    rDilLpm        : REAL;   // 加白水 [L/min] / Dilution water [L/min]
    rTotalLpm      : REAL;   // 总流量 [L/min] / Total flow [L/min]
    rMixRatio      : REAL;   // 稀释比 [-] / Water-to-stock ratio [-]
    nLevel         : INT;    // 等级 / Level
    bBad           : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDiluteFactor  : REAL;   // 稀释倍数 C入/C出 [-] / Dilution factor [-]
    rExcessPct     : REAL;   // 浓度超出目标 [%] / Consistency excess [%]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_PaperStockDilutionWater := -1.0;
rDilLpm := 0.0;
rTotalLpm := 0.0;
rMixRatio := 0.0;
nLevel := 0;
bBad := FALSE;
rDiluteFactor := 0.0;
rExcessPct := 0.0;

// 段 2｜非有限拦截
IF NOT (rStockLpm > -DL_BIG AND rStockLpm < DL_BIG)
   OR NOT (rConsInPct > -DL_BIG AND rConsInPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rTargetConsPct > -DL_BIG AND rTargetConsPct < DL_BIG)
   OR NOT (rTolPct > -DL_BIG AND rTolPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：三者均为浓度，须开区间；允差非负
IF rStockLpm <= DL_EPS OR rConsInPct <= 0.0 OR rConsInPct >= 100.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rTargetConsPct <= 0.0 OR rTargetConsPct >= 100.0 OR rTolPct < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜目标浓度必须严格低于来浆浓度，否则不是稀释而是浓缩
IF rTargetConsPct >= rConsInPct THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 5｜稀释倍数与加水量
rDiluteFactor := rConsInPct / rTargetConsPct;
rDilLpm := rStockLpm * (rDiluteFactor - 1.0);
rTotalLpm := rStockLpm + rDilLpm;
IF NOT (rTotalLpm > -DL_BIG AND rTotalLpm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 6｜稀释比（水量/浆量），自校验量纲：应等于 稀释倍数−1
IF rStockLpm > DL_EPS THEN
    rMixRatio := rDilLpm / rStockLpm;
END_IF;

// 段 7｜分级：按超出目标的相对量（≥50% 预警、≥100% 严重）
rExcessPct := (rDiluteFactor - 1.0) * 100.0;   // 与 rMixRatio 同源，恒非负（段 4 已挡倒挂）
IF rExcessPct >= 100.0 THEN
    nLevel := 2;
ELSIF rExcessPct >= 50.0 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PaperStockDilutionWater := rDilLpm;
END_FUNCTION
