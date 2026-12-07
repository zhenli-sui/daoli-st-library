(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReturnSludgeRatioCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水处理·回流污泥
 * 功能 (Function)       :
 *   用二沉池的固体平衡反算污泥回流比 R，并输出对应的回流泵流量。
 *   推导（稳态、忽略二沉池内源增长）：
 *     进入二沉池的固体 = Q×(1+R)×MLSS
 *     回流带走 = Q×R×RSS；剩余排泥与出水 SS 忽略
 *     → R = MLSS / (RSS − MLSS)
 *   这个式子的价值在于：它把"回流比"从经验值变成了可核算量。现场常见错误是沿用
 *   设计 R=1.0 而不随 MLSS 调整，导致 MLSS 高时二沉池固体负荷超标（翻泥），
 *   MLSS 低时回流又浪费能耗。用 RSS（回流污泥浓度）实时反算，能提前看到
 *   "R 已到 1.4 还在涨"这种恶化趋势。
 *   约束：RSS ≤ MLSS 时公式无解（物理上不可能），本件判无效而不是给负数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《室外排水设计标准》GB 50014
 *                         第 6.6 节（回流比与固体负荷）与 Metcalf & Eddy 第 8 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 只算比率与流量；回流泵控制由上层实现
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] fQ    : REAL ｜ 进水流量 m³/h
// [IN ] fMlss : REAL ｜ 混合液 MLSS mg/L
// [IN ] fRss  : REAL ｜ 回流污泥浓度 mg/L（应为 MLSS 的 2~4 倍）
// [IN ] fRMin : REAL ｜ 工艺允许最小回流比（0.3..1.0，防沉淀池缺氧）
// [IN ] fRMax : REAL ｜ 工艺允许最大回流比（1.0..3.0，防固体负荷超标）
// [OUT] fR    : REAL ｜ 计算回流比
// [OUT] fRPump: REAL ｜ 回流流量 m³/h = Q×R
// [OUT] fSolidLoad : REAL ｜ 二沉池固体负荷 kg/(m²·h) 所需的进池固体量 kg/h（不含池面积）
// [OUT] nTier : INT ｜ 0 正常 1 低于下限 2 高于上限 3 无解
// [OUT] bClamp: BOOL｜ 计算值被限幅到 [fRMin,fRMax] 后才使用
// [OUT] bOk   : BOOL｜ 输入有效且 RSS > MLSS
// 计算口径 / formula: fR = MLSS/(RSS−MLSS)；fRPump = Q×R；固体内流量 = Q×(1+R)×MLSS/1000
// 调用示例 / usage:
//   bOk := FC_DL_ReturnSludgeRatioCalc(fQ := 500.0, fMlss := 3500.0, fRss := 9000.0,
//            fRMin := 0.5, fRMax := 1.5, fR => fRr, fRPump => fQr,
//            fSolidLoad => fSl, nTier => nT, bClamp => bC, bOk => bK);
//   // 3500/(9000−3500)=0.636；回流 318 m³/h；进二沉池固体 2.72 t/h
// 扫描周期 / scan:  每 30~60 s 随 MLSS 更新；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ReturnSludgeRatioCalc : BOOL
VAR_INPUT
    fQ    : REAL;
    fMlss : REAL;
    fRss  : REAL;
    fRMin : REAL;
    fRMax : REAL;
END_VAR
VAR_OUTPUT
    fR         : REAL;
    fRPump     : REAL;
    fSolidLoad : REAL;
    nTier      : INT;
    bClamp     : BOOL;
    bOk        : BOOL;
END_VAR
VAR
    fDen : REAL;
    fRaw : REAL;
END_VAR

fR := 0.0;
fRPump := 0.0;
fSolidLoad := 0.0;
nTier := 0;
bClamp := FALSE;
bOk := FALSE;

// 段 1｜有效域
IF (fQ <= 0.0) OR (fQ > 20000.0) THEN
    FC_DL_ReturnSludgeRatioCalc := FALSE;
    RETURN;
END_IF;
IF (fMlss <= 0.0) OR (fMlss > 15000.0) THEN
    FC_DL_ReturnSludgeRatioCalc := FALSE;
    RETURN;
END_IF;
IF (fRss <= 0.0) OR (fRss > 30000.0) THEN
    FC_DL_ReturnSludgeRatioCalc := FALSE;
    RETURN;
END_IF;
IF (fRMin <= 0.0) OR (fRMax <= fRMin) THEN
    FC_DL_ReturnSludgeRatioCalc := FALSE;
    RETURN;
END_IF;

// 段 2｜分母防线：RSS 必须显著大于 MLSS，否则浓缩比失真（<5% 差异时 R 会爆到 20 以上）
fDen := fRss - fMlss;
IF fDen <= (fMlss * 0.05) THEN
    nTier := 3;
    FC_DL_ReturnSludgeRatioCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜反算与限幅
fRaw := fMlss / fDen;
fR := fRaw;
IF fR < fRMin THEN
    fR := fRMin;
    nTier := 1;
    bClamp := TRUE;
ELSIF fR > fRMax THEN
    fR := fRMax;
    nTier := 2;
    bClamp := TRUE;
END_IF;

// 段 4｜派生量
fRPump := fQ * fR;
fSolidLoad := (fQ * (1.0 + fR) * fMlss) / 1000.0;   // kg/h，除以池面积即得 kg/(m²·h)

bOk := TRUE;
FC_DL_ReturnSludgeRatioCalc := TRUE;
END_FUNCTION
