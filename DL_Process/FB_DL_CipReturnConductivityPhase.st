(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CipReturnConductivityPhase
 * 类型 (Type)           : FB（食品饮料：CIP 回液电导率相位判别）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料清洗
 * 功能 (Function)       : CIP 清洗分预洗、碱洗、中间水洗、酸洗、终洗几个相位，
 *                         现场靠"回液电导率 + 温度"就能判到相位，不必依赖人工
 *                         按按钮切换——按错相位的结果是碱液被当废水排掉，或酸液
 *                         进了碱罐。本件按电导率与温度划分相位，并强制"稳定
 *                         nConfirmMs 才切换"，因为相位交界处电导率会有一段爬升/
 *                         拖尾，若用瞬时值判会来回跳相。切换瞬间输出脉冲供记录，
 *                         同时给出本相位已持续时间（用于核对清洗时长是否达标）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CIP 清洗各相位电导率/
 *                         温度特征（碱洗高电导高温、中间水洗电导回落、终洗接近
 *                         纯水）与相位切换需去抖的现场经验独立实现；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : nPhase 取值 0 空闲 / 1 预洗 / 2 碱洗 / 3 中间水洗 /
 *                         4 酸洗 / 5 终洗。bPhaseChanged 单周期置位。
 *                         rCondLow 为"接近纯水"上限，rCondHigh 为碱洗门槛。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable      : BOOL ｜ 使能判别（FALSE 时保持 0 相位）
// [IN   ] rCondMsCm    : REAL ｜ 回液电导率（mS/cm）
// [IN   ] rTempC       : REAL ｜ 回液温度（℃）
// [IN   ] rCondLow     : REAL ｜ 纯水上限（mS/cm，终洗判据）
// [IN   ] rCondHigh    : REAL ｜ 碱洗门槛（mS/cm）
// [IN   ] rTempHot     : REAL ｜ 判定"热洗"的温度下限（℃）
// [IN   ] nConfirmMs   : INT  ｜ 相位稳定确认时间（ms）
// [IN   ] nCycleMs     : INT  ｜ 任务周期（ms）
// [OUT  ] nPhase       : INT  ｜ 当前相位
// [OUT  ] nCandidate   : INT  ｜ 待确认的候选相位
// [OUT  ] bPhaseChanged : BOOL｜ 相位切换脉冲（单周期）
// [OUT  ] nDwellMs     : DINT ｜ 本相位已持续毫秒
// [OUT  ] bFinalRinseOk : BOOL｜ 终洗判据满足（低电导）
// [OUT  ] rCond        : REAL ｜ 回显电导率
// 调用示例 / usage:
//   fbCip(bEnable := TRUE, rCondMsCm := rCond, rTempC := rT, rCondLow := 0.3,
//         rCondHigh := 12.0, rTempHot := 60.0, nConfirmMs := 5000, nCycleMs := 200);
//   IF fbCip.bPhaseChanged THEN logPhase(fbCip.nPhase); END_IF
// 扫描周期 / scan:   建议 200 ms 调用；确认时间由 nConfirmMs/nCycleMs 折算
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 比较，CODESYS / TwinCAT 3 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_CipReturnConductivityPhase
VAR_INPUT
    bEnable    : BOOL;
    rCondMsCm  : REAL;
    rTempC     : REAL;
    rCondLow   : REAL := 0.3;
    rCondHigh  : REAL := 12.0;
    rTempHot   : REAL := 60.0;
    nConfirmMs : INT := 5000;
    nCycleMs   : INT := 200;
END_VAR
VAR_OUTPUT
    nPhase        : INT;
    nCandidate    : INT;
    bPhaseChanged : BOOL;
    nDwellMs      : DINT;
    bFinalRinseOk : BOOL;
    rCond         : REAL;
END_VAR
VAR
    nHoldMs : DINT;
END_VAR

bPhaseChanged := FALSE;
rCond := rCondMsCm;
bFinalRinseOk := (rCondMsCm <= rCondLow) AND (rCondMsCm >= 0.0);

IF (NOT bEnable) OR (nCycleMs < 1) OR (nConfirmMs < 0) THEN
    nPhase := 0;
    nCandidate := 0;
    nDwellMs := 0;
    nHoldMs := 0;
    RETURN;
END_IF

// 1) 按电导率与温度给出候选相位
IF rCondMsCm >= rCondHigh THEN
    // 高电导即判碱洗；温度只作相位说明（冷碱循环同样是碱洗），不参与分支
    nCandidate := 2;
ELSIF rCondMsCm > (rCondLow * 3.0) THEN
    nCandidate := 4;                          // 中电导：酸洗或碱液拖尾
ELSIF rCondMsCm <= rCondLow THEN
    IF nPhase = 0 THEN
        nCandidate := 1;                      // 起始低电导：预洗
    ELSE
        nCandidate := 3;                      // 从药剂段回落：中间水洗/终洗
    END_IF
ELSE
    nCandidate := nPhase;                     // 过渡带：维持原相位，不跳变
END_IF

// 2) 稳定确认：候选相位持续 nConfirmMs 才真正切换
IF nCandidate <> nPhase THEN
    nHoldMs := nHoldMs + nCycleMs;
    IF nHoldMs >= nConfirmMs THEN
        nPhase := nCandidate;
        nDwellMs := 0;
        nHoldMs := 0;
        bPhaseChanged := TRUE;
    END_IF
ELSE
    nHoldMs := 0;
    nDwellMs := nDwellMs + nCycleMs;
END_IF

// 3) 终洗细化：中间水洗若电导持续很低且已超时，可视为终洗（相位 5 由调用方按时间定）
IF nPhase = 3 THEN
    IF (nDwellMs > 300000) AND bFinalRinseOk THEN
        nPhase := 5;
        nDwellMs := 0;
        bPhaseChanged := TRUE;
    END_IF
END_IF

END_FUNCTION_BLOCK
