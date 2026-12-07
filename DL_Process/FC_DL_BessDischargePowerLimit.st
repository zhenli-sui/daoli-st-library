(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessDischargePowerLimit
 * 类型 (Type)           : FC（储能：放电功率限幅，低 SOC 递减 + 高温降额 + 峰值/持续双档）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·储能
 * 功能 (Function)       : 放电限功率与充电不是"符号相反"就能复用：放电侧真正的约束
 *                         是①低 SOC 段电压跌落（继续放大电流会直接触发欠压保护，
 *                         且对电芯造成深度放电损伤）②高温段倍率能力下降（散热跟不上，
 *                         持续大电流会引起温升正反馈）③**峰值与持续两档不同**——
 *                         PCS 调频需要秒级短时峰值，而电池只允许有限时间，本件按
 *                         持续时间 tHoldSec 给出"还可继续用峰值"的许可位，超时自动
 *                         跌回持续档，不需要外部计时器。
 *                         与充电限功率件的差异点：无低温禁充（放电低温只影响可用容量），
 *                         增设峰值/持续双档与保持时间判据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 36276 放电倍率与温度
 *                         关系、GB/T 34131 储能电池持续/峰值放电能力定义独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 输出 rContKw（持续上限）与 rPeakKw（峰值上限），
 *                         bPeakAllowed 为当前是否仍可用峰值（由 tHoldSec 与
 *                         bPeakReq 共同决定）。nLimiter 同一套原因码：
 *                         0 无限幅 1 SOC 2 单体电压 3 高温 4 峰值超时。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSoc          : REAL ｜ 当前 SOC（%）
// [IN   ] rCellVMin     : REAL ｜ 最低单体电压（V）
// [IN   ] rTempMax      : REAL ｜ 最高单体温度（℃）
// [IN   ] rRatedKw      : REAL ｜ 额定放电功率（kW，正数）
// [IN   ] rPeakRatio    : REAL ｜ 峰值倍率（相对额定），建议 1.5
// [IN   ] tHoldSec      : REAL ｜ 峰值允许持续时长（s），建议 10.0
// [IN   ] tPeakElapsed  : REAL ｜ 本轮峰值已持续时长（s，由调用方计时）
// [IN   ] bPeakReq      : BOOL ｜ 调度请求峰值档
// [IN   ] rSocTaper     : REAL ｜ 低 SOC 递减起点（%），建议 20.0
// [IN   ] rSocStop      : REAL ｜ 低 SOC 停止点（%），建议 5.0
// [IN   ] rCellVTaper   : REAL ｜ 单体电压递减起点（V），建议 3.20（磷酸铁锂 3.00）
// [IN   ] rCellVCut     : REAL ｜ 单体电压截止（V），建议 2.80（磷酸铁锂 2.50）
// [IN   ] rTempHighTaper: REAL ｜ 高温递减起点（℃），建议 45.0
// [OUT  ] rContKw       : REAL ｜ 持续放电上限（kW）
// [OUT  ] rPeakKw       : REAL ｜ 峰值放电上限（kW）
// [OUT  ] rLimitKw      : REAL ｜ 本周期实际可用上限（按 bPeakAllowed 选档）
// [OUT  ] rFactor       : REAL ｜ 综合降额系数 0~1
// [OUT  ] nLimiter      : INT  ｜ 主导约束
// [OUT  ] bPeakAllowed  : BOOL ｜ 允许使用峰值档
// [OUT  ] bDerated      : BOOL ｜ 发生降额
// [OUT  ] bValid        : BOOL ｜ 参数合法
// 调用示例 / usage: nRc := FC_DL_BessDischargePowerLimit(rSoc := rSoc, rCellVMin := rVmin,
//     rTempMax := rTmax, rRatedKw := 500.0, rPeakRatio := 1.5, tHoldSec := 10.0,
//     tPeakElapsed := rPeakT, bPeakReq := bFreqReg, rSocTaper := 20.0, rSocStop := 5.0,
//     rCellVTaper := 3.00, rCellVCut := 2.50, rTempHighTaper := 45.0,
//     rContKw => rCont, rPeakKw => rPeak, rLimitKw => rLim, rFactor => rF,
//     nLimiter => nWhy, bPeakAllowed => bPeakOk, bDerated => bDer, bValid => bOk);
// 扫描周期 / scan:   纯函数；随调度周期调用（100ms~1s），无循环
// 运行环境 / env:   IEC 61131-3 标准 ST；实数四则与比较，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_BessDischargePowerLimit : INT
VAR_INPUT
    rSoc           : REAL;
    rCellVMin      : REAL;
    rTempMax       : REAL;
    rRatedKw       : REAL;
    rPeakRatio     : REAL;
    tHoldSec       : REAL;
    tPeakElapsed   : REAL;
    bPeakReq       : BOOL;
    rSocTaper      : REAL;
    rSocStop       : REAL;
    rCellVTaper    : REAL;
    rCellVCut      : REAL;
    rTempHighTaper : REAL;
END_VAR
VAR_OUTPUT
    rContKw      : REAL;
    rPeakKw      : REAL;
    rLimitKw     : REAL;
    rFactor      : REAL;
    nLimiter     : INT;
    bPeakAllowed : BOOL;
    bDerated     : BOOL;
    bValid       : BOOL;
END_VAR
VAR
    rFSoc  : REAL;
    rFV    : REAL;
    rFT    : REAL;
    rMin   : REAL;
END_VAR

FC_DL_BessDischargePowerLimit := 0;
rContKw := 0.0;
rPeakKw := 0.0;
rLimitKw := 0.0;
rFactor := 0.0;
nLimiter := 0;
bPeakAllowed := FALSE;
bDerated := FALSE;
bValid := FALSE;

IF (rRatedKw <= 0.0) OR (rPeakRatio < 1.0) OR (rSocTaper <= rSocStop)
   OR (rCellVTaper <= rCellVCut) OR (tHoldSec <= 0.0) THEN
    FC_DL_BessDischargePowerLimit := 1;
    RETURN;
END_IF

(* 1) 低 SOC：rSocTaper 以下线性递减，到 rSocStop 归零 *)
IF rSoc >= rSocTaper THEN
    rFSoc := 1.0;
ELSIF rSoc <= rSocStop THEN
    rFSoc := 0.0;
ELSE
    rFSoc := (rSoc - rSocStop) / (rSocTaper - rSocStop);
END_IF

(* 2) 单体低压：rCellVTaper 以下线性递减 *)
IF rCellVMin >= rCellVTaper THEN
    rFV := 1.0;
ELSIF rCellVMin <= rCellVCut THEN
    rFV := 0.0;
ELSE
    rFV := (rCellVMin - rCellVCut) / (rCellVTaper - rCellVCut);
END_IF

(* 3) 高温：45℃ 起线性衰减，60℃ 归零 *)
IF rTempMax <= rTempHighTaper THEN
    rFT := 1.0;
ELSIF rTempMax >= 60.0 THEN
    rFT := 0.0;
ELSE
    rFT := (60.0 - rTempMax) / (60.0 - rTempHighTaper);
END_IF

(* 4) 取最小，并给出主导约束 *)
rMin := rFSoc;
nLimiter := 0;
IF rFSoc < 1.0 THEN
    nLimiter := 1;
END_IF
IF rFV < rMin THEN
    rMin := rFV;
    nLimiter := 2;
END_IF
IF rFT < rMin THEN
    rMin := rFT;
    nLimiter := 3;
END_IF

(* 5) 峰值档许可：请求峰值 且 本轮已用时长未超限 且 无障碍降额 *)
bPeakAllowed := bPeakReq AND (tPeakElapsed < tHoldSec) AND (rMin > 0.0);
IF bPeakReq AND (tPeakElapsed >= tHoldSec) THEN
    bPeakAllowed := FALSE;
    IF nLimiter = 0 THEN
        nLimiter := 4;
    END_IF
END_IF

rContKw := rRatedKw * rMin;
rPeakKw := rRatedKw * rPeakRatio * rMin;
IF bPeakAllowed THEN
    rLimitKw := rPeakKw;
ELSE
    rLimitKw := rContKw;
END_IF

IF rLimitKw < 0.0 THEN
    rLimitKw := 0.0;
END_IF
IF rContKw < 0.0 THEN
    rContKw := 0.0;
END_IF
IF rPeakKw < 0.0 THEN
    rPeakKw := 0.0;
END_IF

rFactor := rMin;
bDerated := (rMin < 1.0);
bValid := TRUE;

END_FUNCTION
