(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrusherCirculatingLoadRatio
 * 类型 (Type)           : FC（矿山：闭路破碎循环负荷率）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山选矿破碎
 * 功能 (Function)       : 闭路破碎里，筛上返料回到破碎机再破一遍，循环负荷率 =
 *                         返料量 / 新给料量。这个数超过 100% 说明筛分或破碎效率
 *                         已经跟不上：破碎机在做无用功、筛子被返料挤满、整条线产量
 *                         卡在循环里。现场常用"返料皮带电流"或"返料秤"估返料量，
 *                         本件按比例算出负荷率并给出与设计值的偏差，同时算总通过量
 *                         （新给料 + 返料）——判断"破碎机是否超负荷"要看总通过量，
 *                         而不是只看新给料，这是最常见的误判点。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据闭路破碎循环负荷（circulating
 *                         load）定义与选矿厂破碎流程设计惯例独立实现；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 新给料为 0 时循环负荷无定义，返回 0 并置 bNoFeed。
 *                         rDesignPct 为设计循环负荷（常见 60~80%），用于判偏离。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rFreshTph    : REAL ｜ 新给料量（t/h）
// [IN   ] rReturnTph   : REAL ｜ 筛上返料量（t/h）
// [IN   ] rDesignPct   : REAL ｜ 设计循环负荷率（%，0 表示不判偏离）
// [IN   ] rMaxPct      : REAL ｜ 允许最大循环负荷率（%）
// [OUT  ] rCirLoadPct  : REAL ｜ 实际循环负荷率（%）
// [OUT  ] rTotalTph    : REAL ｜ 总通过量（t/h）
// [OUT  ] rDevPct      : REAL ｜ 与设计值偏差（%）
// [OUT  ] bOverload    : BOOL ｜ 超过允许上限
// [OUT  ] bNoFeed      : BOOL ｜ 无新给料（负荷率无定义）
// 调用示例 / usage:
//   rCir := FC_DL_CrusherCirculatingLoadRatio(rFreshTph := rFresh,
//       rReturnTph := rRet, rDesignPct := 70.0, rMaxPct := 120.0,
//       rCirLoadPct => rC, rTotalTph => rT, rDevPct => rD,
//       bOverload => bOL, bNoFeed => bNF);
// 扫描周期 / scan:   纯函数；按 10 s 平滑后的流量调用（瞬时值噪声大）
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 四则，CODESYS / TwinCAT 3 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_CrusherCirculatingLoadRatio : REAL
VAR_INPUT
    rFreshTph  : REAL;
    rReturnTph : REAL;
    rDesignPct : REAL := 70.0;
    rMaxPct    : REAL := 120.0;
END_VAR
VAR_OUTPUT
    rCirLoadPct : REAL;
    rTotalTph   : REAL;
    rDevPct     : REAL;
    bOverload   : BOOL;
    bNoFeed     : BOOL;
END_VAR
VAR
    rRet : REAL;
END_VAR

FC_DL_CrusherCirculatingLoadRatio := 0.0;
rCirLoadPct := 0.0;
rTotalTph := 0.0;
rDevPct := 0.0;
bOverload := FALSE;
bNoFeed := FALSE;

rRet := rReturnTph;
IF rRet < 0.0 THEN
    rRet := 0.0;
END_IF
rTotalTph := rFreshTph + rRet;

IF rFreshTph <= 0.0 THEN
    bNoFeed := TRUE;                           // 停机或断料，负荷率无意义
    RETURN;
END_IF

rCirLoadPct := rRet / rFreshTph * 100.0;

IF rDesignPct > 0.0 THEN
    rDevPct := (rCirLoadPct - rDesignPct) / rDesignPct * 100.0;
END_IF

bOverload := (rMaxPct > 0.0) AND (rCirLoadPct > rMaxPct);

FC_DL_CrusherCirculatingLoadRatio := rCirLoadPct;

END_FUNCTION
