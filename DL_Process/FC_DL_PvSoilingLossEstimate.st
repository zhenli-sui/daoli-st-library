(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvSoilingLossEstimate
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏·积灰损失
 * 功能 (Function)       :
 *   积灰损失与日均积灰速率，并用降雨量做“自然清洗”复位判定。
 *     soiling% = (1 − Imeas/IClean) × 100 ；rate%/d = soiling% / max(days,1)
 *   为什么必须配一个清洁参考组：只测运行组会把云层、温度、组串失配都算进积灰，
 *   同一朝向、同一型号的清洁参考件是唯一能把积灰单独分离出来的手段。
 *   降雨复位阈值取 5 mm/24 h：小于这个量只会把灰推成泥带，反而更脏（现场经验值，
 *   与 IEC 61724 的污渍比定义一致，阈值可按站点气候整定）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据IEC 60904-1（光伏电流-电压特性测量）、IEC 61215/61730（组件设计鉴定）、IEC 62548（光伏阵列设计）、GB/T 19964（光伏发电站接入电力系统技术规定）、IEC 62446-1（并网系统文档与验收）、IEC 62619/62933-5-2（储能安全）、IEEE 1188（铅酸）与 GB/T 36276（电力储能用锂离子电池）第 6 章容量与效率试验
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只计算污渍比，不触发清洗；IClean ≤0 或测量值大于清洁值时判数据异常
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fIClean       : REAL                     ｜ 清洁参考组件电流 A（>0）
// [IN  ] fIMeas        : REAL                     ｜ 运行组件电流 A（>0）
// [IN  ] fRain24h      : REAL                     ｜ 近 24 h 降雨量 mm（0..300）
// [IN  ] nDaysSinceClean : INT                      ｜ 距上次清洗/复位天数（1..365）
// [IN  ] fRainResetMm  : REAL                     ｜ 自然清洗阈值 mm（典型 5.0）
// [OUT ] fSoilingPct   : REAL                     ｜ 当前污渍损失 %
// [OUT ] fDailyRatePct : REAL                     ｜ 日均积灰速率 %/d
// [OUT ] bRainReset    : BOOL                     ｜ 降雨达到复位阈值，可按已清洗计
// [OUT ] bOk           : BOOL                     ｜ 数据可信
// 计算口径 / formula: soiling% = (1 − Imeas/IClean)×100；rate = soiling%/days
// 调用示例 / usage:
//   bOk := FC_DL_PvSoilingLossEstimate(fIClean := 9.80, fIMeas := 9.31,
//            fRain24h := 0.0, nDaysSinceClean := 14, fRainResetMm := 5.0,
//            fSoilingPct => fS, fDailyRatePct => fR, bRainReset => bR, bOk => bV);
//   // (1 − 9.31/9.80)×100 = 5.0 %；14 天 → 0.357 %/d
// 扫描周期 / scan:  每日固定时刻（建议清晨低辐照前）评估一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvSoilingLossEstimate : BOOL
VAR_INPUT
    fIClean        : REAL;
    fIMeas         : REAL;
    fRain24h       : REAL;
    nDaysSinceClean : INT;
    fRainResetMm   : REAL;
END_VAR
VAR_OUTPUT
    fSoilingPct    : REAL;
    fDailyRatePct  : REAL;
    bRainReset     : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fN             : REAL;
END_VAR
bOk := FALSE; fSoilingPct := 0.0; fDailyRatePct := 0.0; bRainReset := FALSE;
IF (fIClean <= 0.0) OR (fIMeas <= 0.0) THEN
    FC_DL_PvSoilingLossEstimate := FALSE;
    RETURN;
END_IF;
IF (nDaysSinceClean < 1) OR (nDaysSinceClean > 365) OR (fRain24h < 0.0) THEN
    FC_DL_PvSoilingLossEstimate := FALSE;
    RETURN;
END_IF;

// 段 1｜污渍比：测量值高于清洁值说明参考件选错或清洗后未复位，判异常
IF fIMeas > fIClean * 1.02 THEN
    FC_DL_PvSoilingLossEstimate := FALSE;
    RETURN;
END_IF;
fSoilingPct := (1.0 - fIMeas / fIClean) * 100.0;
IF fSoilingPct < 0.0 THEN fSoilingPct := 0.0; END_IF;

// 段 2｜日均速率（按自上次清洗以来的天数平摊）
fN := INT_TO_REAL(nDaysSinceClean);
fDailyRatePct := fSoilingPct / fN;

// 段 3｜自然清洗判定
bRainReset := fRain24h >= fRainResetMm;
bOk := TRUE;
FC_DL_PvSoilingLossEstimate := bOk;
END_FUNCTION
