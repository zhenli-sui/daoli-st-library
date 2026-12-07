(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SubstrateMoistureBalance
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业基质栽培
 * 功能 (Function)       : 基质槽的水量平衡。基质栽培控水靠"灌多少、排多少"，含水率
 *                         不是直接测得的（电容式水分传感器在高温高盐下漂移很大），
 *                         而是用平衡式递推：本次含水率 = 上次 + 灌入 − 作物吸收 −
 *                         排出。三个必须显式处理的点：① 排出量大于灌入量说明传感器
 *                         或流量计有一个错，不能当成"负含水率"继续算；② 吸收量无法
 *                         直测，用 ET0×Kc 折算并置为估算标志；③ 排液率（drain%）
 *                         是比含水率更可靠的健康指标，持续低于 10% 说明基质已干缩、
 *                         高于 40% 说明灌多了在洗肥。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据基质栽培水量平衡（in-out-uptake）
 *                         与 FAO-56 Kc 折算独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 体积单位统一为 L/m2（或每槽升数，口径一致即可）；含水率为
 *                         体积比 0..1。bInconsist 表示排出+吸收>灌入+存量，需人工核表。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rPrevMoisture : REAL ｜ 上次体积含水率 0..1
// [IN   ] rIrrigL      : REAL ｜ 本次灌入量 L/m2
// [IN   ] rDrainL      : REAL ｜ 本次排出量 L/m2
// [IN   ] rSubstrateL  : REAL ｜ 基质体积 L/m2
// [IN   ] rEt0Mm       : REAL ｜ 同期参考蒸散 mm（=L/m2）
// [IN   ] rKc          : REAL ｜ 作物系数
// [OUT  ] rMoisture    : REAL ｜ 新含水率 0..1
// [OUT  ] rUptakeL     : REAL ｜ 估算吸收量 L/m2
// [OUT  ] rDrainPct    : REAL ｜ 排液率 %
// [OUT  ] bUptakeEst   : BOOL ｜ 吸收量为估算
// [OUT  ] bDryRisk     : BOOL ｜ 含水率低于下限（默认 0.55）
// [OUT  ] bWetRisk     : BOOL ｜ 含水率高于上限（默认 0.85）
// [OUT  ] bInconsist   : BOOL ｜ 水量不平（计量有错）
// [OUT  ] bBad         : BOOL ｜ 参数非法
// [RET  ] 新含水率    : REAL
// 计算口径 / formula: θ' = θ + (灌-排-吸收)/Vsub；吸收≈ET0*Kc；排液率=排/灌*100
// 调用示例 / usage: r := FC_DL_SubstrateMoistureBalance(rPrevMoisture := 0.68, rIrrigL := 3.2,
//   rDrainL := 0.8, rSubstrateL := 8.0, rEt0Mm := 1.8, rKc := 0.9, rMoisture => rTh,
//   rUptakeL => rUp, rDrainPct => rDp, bUptakeEst => bEst, bDryRisk => bDry,
//   bWetRisk => bWet, bInconsist => bInc, bBad => bBd);
// 扫描周期 / scan:  每个灌溉周期结束调用一次；FC 无状态，含水率由上层保持
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 运算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SubstrateMoistureBalance : REAL
VAR_INPUT
    rPrevMoisture : REAL;
    rIrrigL       : REAL;
    rDrainL       : REAL;
    rSubstrateL   : REAL;
    rEt0Mm        : REAL := 0.0;
    rKc           : REAL := 1.0;
    rMoistureLow  : REAL := 0.55;
    rMoistureHigh : REAL := 0.85;
END_VAR
VAR_OUTPUT
    rMoisture  : REAL;
    rUptakeL   : REAL;
    rDrainPct  : REAL;
    bUptakeEst : BOOL;
    bDryRisk   : BOOL;
    bWetRisk   : BOOL;
    bInconsist : BOOL;
    bBad       : BOOL;
END_VAR
VAR
    rDelta : REAL;
END_VAR

FC_DL_SubstrateMoistureBalance := 0.0;
rMoisture := rPrevMoisture;
rUptakeL := 0.0;
rDrainPct := 0.0;
bUptakeEst := TRUE;
bDryRisk := FALSE;
bWetRisk := FALSE;
bInconsist := FALSE;
bBad := FALSE;

IF (rPrevMoisture < 0.0) OR (rPrevMoisture > 1.0) OR (rSubstrateL <= 0.0)
   OR (rIrrigL < 0.0) OR (rDrainL < 0.0) OR (rEt0Mm < 0.0) OR (rKc <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF rIrrigL > 0.0 THEN
    rDrainPct := rDrainL / rIrrigL * 100.0;
ELSE
    rDrainPct := 0.0;
END_IF;

// 吸收量只能估算（ET0×Kc），这里明确置标志，避免上层当成实测值
rUptakeL := rEt0Mm * rKc;
IF rUptakeL < 0.0 THEN
    rUptakeL := 0.0;
END_IF;

rDelta := (rIrrigL - rDrainL - rUptakeL) / rSubstrateL;
rMoisture := rPrevMoisture + rDelta;

// 物理不可能：排出 + 吸收 超过 灌入 + 存量
IF (rDrainL + rUptakeL) > (rIrrigL + rPrevMoisture * rSubstrateL + 0.001) THEN
    bInconsist := TRUE;
    rMoisture := rPrevMoisture;   // 计量有错时不改状态，等人工核对
    FC_DL_SubstrateMoistureBalance := rMoisture;
    RETURN;
END_IF;

IF rMoisture < 0.0 THEN
    rMoisture := 0.0;
END_IF;
IF rMoisture > 1.0 THEN
    rMoisture := 1.0;
END_IF;

bDryRisk := rMoisture < rMoistureLow;
bWetRisk := rMoisture > rMoistureHigh;

FC_DL_SubstrateMoistureBalance := rMoisture;
END_FUNCTION
