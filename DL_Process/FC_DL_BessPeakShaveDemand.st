(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessPeakShaveDemand
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·储能·削峰需求
 * 功能 (Function)       :
 *   由负荷采样序列与需量目标反算削峰功率、削峰电量与持续时间。
 *     Pneed = max(Load_i − Target) ；E = Σ max(0, Load_i − Target) × Δt
 *     t = 超限点数 × Δt
 *   为什么功率与电量要分开报：功率决定 PCS 选型（kW），电量决定电池容量（kWh）；
 *   只看最大需量会把电池配小——尖峰只持续 15 min，但扛过它需要的是能量而不是功率。
 *   目标值应取需量申报值的 95% 左右留死区，否则控制器会在目标线上反复投切。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据IEC 60904-1（光伏电流-电压特性测量）、IEC 61215/61730（组件设计鉴定）、IEC 62548（光伏阵列设计）、GB/T 19964（光伏发电站接入电力系统技术规定）、IEC 62446-1（并网系统文档与验收）、IEC 62619/62933-5-2（储能安全）、IEEE 1188（铅酸）与 GB/T 36276（电力储能用锂离子电池）第 6 章容量与效率试验
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只做需求测算，不做充放电调度；点数越界或目标 ≤0 时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nPts          : INT                      ｜ 采样点数（1..96）
// [IN  ] aLoadKw       : ARRAY[0..95] OF REAL     ｜ 各点有功负荷 kW（0..100000）
// [IN  ] fTargetKw     : REAL                     ｜ 需量目标 kW（>0）
// [IN  ] fDtH          : REAL                     ｜ 单点时长 h（典型 0.25）
// [OUT ] fPeakKw       : REAL                     ｜ 需要削减的最大功率 kW
// [OUT ] fEnergyKwh    : REAL                     ｜ 需要削减的电量 kWh
// [OUT ] fDurationH    : REAL                     ｜ 超限累计时长 h
// [OUT ] nExceedPts    : INT                      ｜ 超限采样点数
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: Ppeak = max(Load−Target)；E = Σ max(0,Load−Target)·Δt
// 调用示例 / usage:
//   bOk := FC_DL_BessPeakShaveDemand(nPts := 96, aLoadKw := aLoad, fTargetKw := 800.0,
//            fDtH := 0.25, fPeakKw => fP, fEnergyKwh => fE, fDurationH => fT,
//            nExceedPts => nN, bOk => bV);
//   // 3 点各超 120/80/40 kW → Ppeak=120 kW，E=(120+80+40)×0.25=60 kWh，t=0.75 h
// 扫描周期 / scan:  按月/按季统计一次，或用 15 min 滚动窗口在线刷新；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BessPeakShaveDemand : BOOL
VAR_INPUT
    nPts           : INT;
    aLoadKw        : ARRAY[0..95] OF REAL;
    fTargetKw      : REAL;
    fDtH           : REAL;
END_VAR
VAR_OUTPUT
    fPeakKw        : REAL;
    fEnergyKwh     : REAL;
    fDurationH     : REAL;
    nExceedPts     : INT;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    fEx            : REAL;
END_VAR
bOk := FALSE; fPeakKw := 0.0; fEnergyKwh := 0.0; fDurationH := 0.0; nExceedPts := 0;
IF (nPts < 1) OR (nPts > 96) OR (fTargetKw <= 0.0) OR (fDtH <= 0.0) THEN
    FC_DL_BessPeakShaveDemand := FALSE;
    RETURN;
END_IF;

// 段 1｜逐点求超出量与最大超出
FOR i := 0 TO nPts - 1 DO
    IF aLoadKw[i] < 0.0 THEN
        FC_DL_BessPeakShaveDemand := FALSE;
        RETURN;
    END_IF;
    fEx := aLoadKw[i] - fTargetKw;
    IF fEx > 0.0 THEN
        fEnergyKwh := fEnergyKwh + fEx * fDtH;
        nExceedPts := nExceedPts + 1;
        IF fEx > fPeakKw THEN fPeakKw := fEx; END_IF;
    END_IF;
END_FOR;

// 段 2｜超限累计时长（点数 × 单点时长）
fDurationH := INT_TO_REAL(nExceedPts) * fDtH;
bOk := TRUE;
FC_DL_BessPeakShaveDemand := bOk;
END_FUNCTION
