(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TexLoomEfficiency
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织·织机效率
 * 功能 (Function)       :
 *   织机运转效率与理论产量核算。
 *     理论纬数 = 转速(r/min) × 运转时间(min)
 *     效率% = 实际纬数 / 理论纬数 × 100
 *     停台率% = 停台时间 / (运转 + 停台) × 100
 *   为什么要用实际纬数而不是产量米数：纬密不同品种无法横向比较，纬数是唯一与品种无关
 *   的运转强度量；效率低但纬密高的机台产量可能更高，混用会把好机台判成差机台。
 *   效率低于 85% 置 bLowEff——这是喷气织机的分界线，低于它先查纬停而不是查车速。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 4743（纱线线密度测定）、GB/T 398（棉本色纱线）、GB/T 4669（机织物单位面积质量测定）、ISO 2060（纱线线密度）、《棉纺手册》第 3 版（支数换算与织造工艺）、GB/T 8629（染色浴比与助剂）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算指标，不改车速；时间为负或转速非正时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nPicksActual  : INT                      ｜ 实际引入纬纱根数（≥0）
// [IN  ] fRpm          : REAL                     ｜ 织机转速 r/min（100..1500）
// [IN  ] fRunMin       : REAL                     ｜ 运转时间 min（0..1440）
// [IN  ] fStopMin      : REAL                     ｜ 停台时间 min（0..1440）
// [OUT ] fTheorPicks   : REAL                     ｜ 理论纬数
// [OUT ] fEffPct       : REAL                     ｜ 运转效率 %
// [OUT ] fStopRatePct  : REAL                     ｜ 停台率 %
// [OUT ] bLowEff       : BOOL                     ｜ 效率低于 85%
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: eff% = picks/(rpm·runMin)×100；stop% = stop/(run+stop)×100
// 调用示例 / usage:
//   bOk := FC_DL_TexLoomEfficiency(nPicksActual := 86400, fRpm := 600.0,
//            fRunMin := 150.0, fStopMin := 10.0, fTheorPicks => fT, fEffPct => fE,
//            fStopRatePct => fS, bLowEff => bL, bOk => bV);
//   // 理论 600×150 = 90000 → 效率 96.0 %；停台率 10/160 = 6.25 %
// 扫描周期 / scan:  班末或每小时统计一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TexLoomEfficiency : BOOL
VAR_INPUT
    nPicksActual   : INT;
    fRpm           : REAL;
    fRunMin        : REAL;
    fStopMin       : REAL;
END_VAR
VAR_OUTPUT
    fTheorPicks    : REAL;
    fEffPct        : REAL;
    fStopRatePct   : REAL;
    bLowEff        : BOOL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; fTheorPicks := 0.0; fEffPct := 0.0; fStopRatePct := 0.0; bLowEff := FALSE;
IF (fRpm <= 0.0) OR (fRunMin < 0.0) OR (fStopMin < 0.0) OR (nPicksActual < 0) THEN
    FC_DL_TexLoomEfficiency := FALSE;
    RETURN;
END_IF;

// 段 1｜理论纬数
fTheorPicks := fRpm * fRunMin;

// 段 2｜效率：无运转时间时效率无意义，置 0 并返回
IF fTheorPicks <= 0.0 THEN
    bOk := TRUE;
    FC_DL_TexLoomEfficiency := bOk;
    RETURN;
END_IF;
fEffPct := INT_TO_REAL(nPicksActual) / fTheorPicks * 100.0;

// 段 3｜停台率
IF (fRunMin + fStopMin) > 0.0 THEN
    fStopRatePct := fStopMin / (fRunMin + fStopMin) * 100.0;
END_IF;

bLowEff := fEffPct < 85.0;
bOk := TRUE;
FC_DL_TexLoomEfficiency := bOk;
END_FUNCTION
