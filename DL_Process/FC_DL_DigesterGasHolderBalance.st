(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DigesterGasHolderBalance
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水处理·污泥厌氧消化
 * 功能 (Function)       :
 *   沼气柜的气量平衡与放空判定：产气 − 用气 − 柜容变化 = 需放空量。
 *   工程价值：沼气柜是"只能存几小时"的缓冲，产气波动（进泥批次、温度变化）
 *   与用气波动（锅炉/热电启停）不同步时，要么柜满放空烧掉（浪费+碳排），
 *   要么柜空导致负压（空气渗入 → 甲烷浓度跌破 50% → 锅炉熄火，甚至爆炸风险）。
 *   本件输出三项：① 当前盈余/缺口 m³/h；② 柜容充满/耗尽的可支撑时间 h；
 *   ③ 放空必要性（bFlareNow）与负压风险（bVacuumRisk）。用"可支撑时间"而不是
 *   "液位百分比"，是因为运行人员真正需要的是"还有多久要动作"。
 *   口径：所有体积为标况 m³（0 ℃、101.325 kPa），若仪表给工况流量需先换算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 50014 第 6.9 节（污泥消化
 *                         与沼气利用）、CJJ 131《污泥处理处置技术规程》气量平衡
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : bReset 清零统计；柜容上下限由调用方给出（不同柜型差异大）
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] fProd    : REAL ｜ 当前产气量 m³/h（标况）
// [IN ] fUse     : REAL ｜ 当前用气量 m³/h（锅炉+热电+火炬自身）
// [IN ] fHolder  : REAL ｜ 沼气柜当前存气量 m³（标况，已折算）
// [IN ] fCapMax  : REAL ｜ 柜容上限 m³
// [IN ] fCapMin  : REAL ｜ 允许最低存气 m³（防负压，通常 5%~10% 柜容）
// [OUT] fNet     : REAL ｜ 盈余 m³/h（负=缺口）
// [OUT] fTimeToFull  : REAL ｜ 按当前盈余充满所需 h（盈余≤0 时为 -1）
// [OUT] fTimeToEmpty : REAL ｜ 按当前缺口耗尽到下限所需 h（缺口≥0 时为 -1）
// [OUT] bFlareNow : BOOL｜ 柜已满且仍盈余，必须放空
// [OUT] bVacuumRisk : BOOL｜ 柜已到下限且仍缺口，负压风险
// [OUT] nTier    : INT ｜ 0 平衡 1 偏紧 2 放空 3 负压风险
// [OUT] bOk      : BOOL｜ 输入有效
// 计算口径 / formula: fNet = fProd − fUse；
//                     fTimeToFull = (fCapMax−fHolder)/fNet；fTimeToEmpty = (fHolder−fCapMin)/(−fNet)
// 调用示例 / usage:
//   bOk := FC_DL_DigesterGasHolderBalance(fProd := 420.0, fUse := 380.0, fHolder := 1750.0,
//            fCapMax := 2000.0, fCapMin := 200.0, fNet => fN, fTimeToFull => fTf,
//            fTimeToEmpty => fTe, bFlareNow => bF, bVacuumRisk => bV, nTier => nT, bOk => bK);
//   // 盈余 40 m³/h，距满柜 250 m³ → 6.25 h 后必须放空或加负荷
// 扫描周期 / scan:  每 10~30 s；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DigesterGasHolderBalance : BOOL
VAR_INPUT
    fProd   : REAL;
    fUse    : REAL;
    fHolder : REAL;
    fCapMax : REAL;
    fCapMin : REAL;
END_VAR
VAR_OUTPUT
    fNet         : REAL;
    fTimeToFull  : REAL;
    fTimeToEmpty : REAL;
    bFlareNow    : BOOL;
    bVacuumRisk  : BOOL;
    nTier        : INT;
    bOk          : BOOL;
END_VAR
VAR
    fRoom : REAL;
    fRoomLow : REAL;
END_VAR

fNet := 0.0;
fTimeToFull := -1.0;
fTimeToEmpty := -1.0;
bFlareNow := FALSE;
bVacuumRisk := FALSE;
nTier := 0;
bOk := FALSE;

// 段 1｜有效域：产气/用气非负；柜容必须 Max > Min ≥ 0
IF (fProd < 0.0) OR (fProd > 100000.0) OR (fUse < 0.0) OR (fUse > 100000.0) THEN
    FC_DL_DigesterGasHolderBalance := FALSE;
    RETURN;
END_IF;
IF (fCapMax <= 0.0) OR (fCapMin < 0.0) OR (fCapMin >= fCapMax) THEN
    FC_DL_DigesterGasHolderBalance := FALSE;
    RETURN;
END_IF;

// 段 2｜存气量钳位：仪表可能给出超量程值，钳到 [0, CapMax]
IF fHolder < 0.0 THEN
    fHolder := 0.0;
END_IF;
IF fHolder > fCapMax THEN
    fHolder := fCapMax;
END_IF;

// 段 3｜净平衡与可支撑时间
fNet  := fProd - fUse;
fRoom := fCapMax - fHolder;
fRoomLow := fHolder - fCapMin;

IF fNet > 0.0001 THEN
    fTimeToFull := fRoom / fNet;
ELSIF fNet < -0.0001 THEN
    IF fRoomLow > 0.0 THEN
        fTimeToEmpty := fRoomLow / (0.0 - fNet);
    ELSE
        fTimeToEmpty := 0.0;           // 已在低限以下，立即动作
    END_IF;
END_IF;

// 段 4｜状态判定：柜位越限优先于时间预测（预测是给缓冲，越限是已发生）
IF (fHolder >= (fCapMax * 0.98)) AND (fNet > 0.0) THEN
    bFlareNow := TRUE;
    nTier := 2;
ELSIF fHolder <= (fCapMin * 1.02) THEN
    bVacuumRisk := TRUE;
    nTier := 3;
ELSIF (fTimeToFull >= 0.0) AND (fTimeToFull < 2.0) THEN
    nTier := 1;
ELSIF (fTimeToEmpty >= 0.0) AND (fTimeToEmpty < 2.0) THEN
    nTier := 1;
ELSE
    nTier := 0;
END_IF;

bOk := TRUE;
FC_DL_DigesterGasHolderBalance := TRUE;
END_FUNCTION
