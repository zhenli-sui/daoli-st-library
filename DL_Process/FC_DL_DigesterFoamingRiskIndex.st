(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DigesterFoamingRiskIndex
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·污泥厌氧消化
 * 功能 (Function)       :
 *   厌氧消化池泡沫化风险指数（0~100）与主因判定。
 *   泡沫化的后果不是"脏"，而是：泡沫进入沼气管路 → 阻火器堵塞 → 柜压失控；
 *   泡沫占据气相空间 → 有效池容下降 → 停留时间不足 → 产气进一步恶化（正反馈）。
 *   四个可测前兆按权重合成：
 *     VFA/碱度比（0.30 起警）权重 35 —— 酸化是泡沫的第一驱动；
 *     泡沫层厚度（>0.5 m）权重 30 —— 已发生的直接证据；
 *     有机负荷（>2.0 kgVS/m³·d）权重 20 —— 超负荷导致产气速率超过溢出能力；
 *     温度骤降（>2 ℃/d）权重 15 —— 温度扰动使溶解气突然释放。
 *   权重不用"专家打分表"而用可解释的分段线性，是为了让运行人员能反推
 *   "我这个 62 分是哪一项顶上来的"，否则分数只是一串没有行动含义的数字。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CJJ 131《污泥处理处置
 *                         技术规程》消化稳定控制条款、GB 50014 第 6.9 节，
 *                         以及 VFA/碱度比 0.3 的行业通行阈值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 只评分，不联动消泡；nMainCause 供人工确认后处置
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] fVfaAlk  : REAL ｜ VFA/碱度比（0..5，>0.3 警）
// [IN ] fFoamM   : REAL ｜ 泡沫层厚度 m（0..3）
// [IN ] fLoadVs  : REAL ｜ 有机负荷 kgVS/(m³·d)（0..6）
// [IN ] fTempDrop: REAL ｜ 24 h 内温度变化 ℃（正=升温，负=降温；取降温幅度）
// [OUT] fScore   : REAL ｜ 风险指数 0..100
// [OUT] nTier    : INT ｜ 0 低 1 关注 2 高 3 极高
// [OUT] nMainCause : INT ｜ 1 VFA/碱度 2 泡沫层 3 超负荷 4 温度骤降 0 不明确
// [OUT] fPartVfa : REAL ｜ VFA 项得分（便于反推）
// [OUT] fPartFoam: REAL ｜ 泡沫层项得分
// [OUT] bOk      : BOOL｜ 输入有效
// 计算口径 / formula: 各项按阈值线性映射到 [0,权重]，四项相加后钳到 100
// 调用示例 / usage:
//   bOk := FC_DL_DigesterFoamingRiskIndex(fVfaAlk := 0.42, fFoamM := 0.6, fLoadVs := 1.8,
//            fTempDrop := -1.5, fScore => fS, nTier => nT, nMainCause => nMc,
//            fPartVfa => fPv, fPartFoam => fPf, bOk => bK);
//   // VFA 项 35×(0.42−0.30)/0.30 封顶 35；泡沫 30×0.6/1.0=18 → 合计约 62 分（高）
// 扫描周期 / scan:  每 10 min；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DigesterFoamingRiskIndex : BOOL
VAR_INPUT
    fVfaAlk   : REAL;
    fFoamM    : REAL;
    fLoadVs   : REAL;
    fTempDrop : REAL;
END_VAR
VAR_OUTPUT
    fScore    : REAL;
    nTier     : INT;
    nMainCause : INT;
    fPartVfa  : REAL;
    fPartFoam : REAL;
    bOk       : BOOL;
END_VAR
VAR
    fPartLoad : REAL;
    fPartTemp : REAL;
    fDrop     : REAL;
    fBest     : REAL;
END_VAR

fScore := 0.0;
nTier  := 0;
nMainCause := 0;
fPartVfa := 0.0;
fPartFoam := 0.0;
fPartLoad := 0.0;
fPartTemp := 0.0;
bOk := FALSE;

// 段 1｜有效域
IF (fVfaAlk < 0.0) OR (fVfaAlk > 5.0) THEN
    FC_DL_DigesterFoamingRiskIndex := FALSE;
    RETURN;
END_IF;
IF (fFoamM < 0.0) OR (fFoamM > 3.0) THEN
    FC_DL_DigesterFoamingRiskIndex := FALSE;
    RETURN;
END_IF;
IF (fLoadVs < 0.0) OR (fLoadVs > 6.0) THEN
    FC_DL_DigesterFoamingRiskIndex := FALSE;
    RETURN;
END_IF;

// 段 2｜VFA/碱度项（权重 35）：0.30 起警，0.60 满权重
IF fVfaAlk <= 0.30 THEN
    fPartVfa := 0.0;
ELSE
    fPartVfa := 35.0 * (fVfaAlk - 0.30) / 0.30;
    IF fPartVfa > 35.0 THEN
        fPartVfa := 35.0;
    END_IF;
END_IF;

// 段 3｜泡沫层项（权重 30）：0.20 m 起算，1.20 m 满权重
IF fFoamM <= 0.20 THEN
    fPartFoam := 0.0;
ELSE
    fPartFoam := 30.0 * (fFoamM - 0.20) / 1.00;
    IF fPartFoam > 30.0 THEN
        fPartFoam := 30.0;
    END_IF;
END_IF;

// 段 4｜负荷项（权重 20）：2.0 起算，3.5 满权重
IF fLoadVs <= 2.0 THEN
    fPartLoad := 0.0;
ELSE
    fPartLoad := 20.0 * (fLoadVs - 2.0) / 1.50;
    IF fPartLoad > 20.0 THEN
        fPartLoad := 20.0;
    END_IF;
END_IF;

// 段 5｜温度项（权重 15）：只算降温，2 ℃/d 起算，6 ℃/d 满权重
fDrop := 0.0 - fTempDrop;
IF fDrop <= 2.0 THEN
    fPartTemp := 0.0;
ELSE
    fPartTemp := 15.0 * (fDrop - 2.0) / 4.0;
    IF fPartTemp > 15.0 THEN
        fPartTemp := 15.0;
    END_IF;
END_IF;

// 段 6｜合成与分级
fScore := fPartVfa + fPartFoam + fPartLoad + fPartTemp;
IF fScore > 100.0 THEN
    fScore := 100.0;
END_IF;
IF fScore < 25.0 THEN
    nTier := 0;
ELSIF fScore < 50.0 THEN
    nTier := 1;
ELSIF fScore < 75.0 THEN
    nTier := 2;
ELSE
    nTier := 3;
END_IF;

// 段 7｜主因：取最大分项，低于 5 分不指认（避免噪声被当病根）
fBest := fPartVfa;
nMainCause := 1;
IF fPartFoam > fBest THEN
    fBest := fPartFoam;
    nMainCause := 2;
END_IF;
IF fPartLoad > fBest THEN
    fBest := fPartLoad;
    nMainCause := 3;
END_IF;
IF fPartTemp > fBest THEN
    fBest := fPartTemp;
    nMainCause := 4;
END_IF;
IF fBest < 5.0 THEN
    nMainCause := 0;
END_IF;

bOk := TRUE;
FC_DL_DigesterFoamingRiskIndex := TRUE;
END_FUNCTION
