(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvInverterClippingLoss
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏·逆变器削顶
 * 功能 (Function)       :
 *   逆变器限功率（削顶）损失与 DC/AC 超配比评估。给定一组等间隔的直流侧功率采样，
 *   把超过交流限值的部分积掉，得到削顶电量与占比。
 *     Eclip = Σ max(0, Pdc_i − PacLim) × Δt ；loss% = Eclip / Etotal × 100
 *   为什么要逐点积而不是用年发电量估：超配比 1.2~1.4 时削顶集中在正午两三个小时，
 *   用平均值会把削顶量算小一半；逐点积才能回答“这块超配到底值不值”。
 *   同时输出超配比与削顶点数占比，便于在“多发一点电”和“多买一台机”之间取舍。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据IEC 60904-1（光伏电流-电压特性测量）、IEC 61215/61730（组件设计鉴定）、IEC 62548（光伏阵列设计）、GB/T 19964（光伏发电站接入电力系统技术规定）、IEC 62446-1（并网系统文档与验收）、IEC 62619/62933-5-2（储能安全）、IEEE 1188（铅酸）与 GB/T 36276（电力储能用锂离子电池）第 6 章容量与效率试验
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只评估既有采样序列；采样点不足或限值 ≤0 时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nPts          : INT                      ｜ 采样点数（1..96）
// [IN  ] aPdc          : ARRAY[0..95] OF REAL     ｜ 各点直流侧功率 kW（0..20000）
// [IN  ] fPacLim       : REAL                     ｜ 逆变器交流输出限值 kW（>0）
// [IN  ] fDtH          : REAL                     ｜ 单点时长 h（典型 0.25）
// [OUT ] fEtotalKwh    : REAL                     ｜ 直流侧总电量 kWh
// [OUT ] fEclipKwh     : REAL                     ｜ 被削掉的电量 kWh
// [OUT ] fLossPct      : REAL                     ｜ 削顶损失占比 %
// [OUT ] fDcAcRatio    : REAL                     ｜ 峰值直流 / 交流限值
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: Eclip = Σ max(0, Pdc−PacLim)·Δt；loss% = Eclip/Etotal×100
// 调用示例 / usage:
//   bOk := FC_DL_PvInverterClippingLoss(nPts := 96, aPdc := aDay, fPacLim := 100.0,
//            fDtH := 0.25, fEtotalKwh => fEt, fEclipKwh => fEc, fLossPct => fLp,
//            fDcAcRatio => fR, bOk => bV);
//   // 峰值 130 kW / 限值 100 kW = 1.30 超配；正午 8 点各超 20 kW → Eclip = 40 kWh
// 扫描周期 / scan:  按日/按月离线评估；纯函数，无状态；采样间隔应 ≤15 min
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvInverterClippingLoss : BOOL
VAR_INPUT
    nPts           : INT;
    aPdc           : ARRAY[0..95] OF REAL;
    fPacLim        : REAL;
    fDtH           : REAL;
END_VAR
VAR_OUTPUT
    fEtotalKwh     : REAL;
    fEclipKwh      : REAL;
    fLossPct       : REAL;
    fDcAcRatio     : REAL;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    fPk            : REAL;
    fEx            : REAL;
END_VAR
bOk := FALSE; fEtotalKwh := 0.0; fEclipKwh := 0.0; fLossPct := 0.0; fDcAcRatio := 0.0;
IF (nPts < 1) OR (nPts > 96) OR (fPacLim <= 0.0) OR (fDtH <= 0.0) THEN
    FC_DL_PvInverterClippingLoss := FALSE;
    RETURN;
END_IF;

// 段 1｜逐点积分，超限部分单列
fPk := 0.0;
FOR i := 0 TO nPts - 1 DO
    IF aPdc[i] < 0.0 THEN
        FC_DL_PvInverterClippingLoss := FALSE;
        RETURN;
    END_IF;
    fEtotalKwh := fEtotalKwh + aPdc[i] * fDtH;
    IF aPdc[i] > fPk THEN fPk := aPdc[i]; END_IF;
    fEx := aPdc[i] - fPacLim;
    IF fEx > 0.0 THEN
        fEclipKwh := fEclipKwh + fEx * fDtH;
    END_IF;
END_FOR;

// 段 2｜占比与超配比（总电量为 0 时不判损失，避免除零）
IF fEtotalKwh > 0.0001 THEN
    fLossPct := fEclipKwh / fEtotalKwh * 100.0;
END_IF;
fDcAcRatio := fPk / fPacLim;
bOk := TRUE;
FC_DL_PvInverterClippingLoss := bOk;
END_FUNCTION
