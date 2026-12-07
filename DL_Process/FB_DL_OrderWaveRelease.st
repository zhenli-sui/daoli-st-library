(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OrderWaveRelease
 * 类型 (Type)           : FB（节流释放 + 填充率判定）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 波次释放节流。一次把当天全部订单放进拣选区，结果是拣货员在 40 个
 *                         巷道之间乱窜、周转箱堆满通道、打包台排队到门外。波次控制的核心
 *                         不是「一次放多少」，而是「按下游产能放、且凑够填充率再放」——
 *                         放太碎会让打包台频繁换单，放太满会堵死拣选区。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据仓储波次拣选（wave picking）的产能
 *                         节流与最小批量（minimum batch）惯例，以及 GB/T 18354 拣选作业
 *                         定义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；实数比较带保护。
 * 接口约定 (Contract)   : 释放条件 = 触发 AND 待拣量 ≥ nMinBatch AND 下游空闲工位 ≥1 AND
 *                         本班已释放 < nShiftLimit；每次最多释放「空闲工位 × nPerStation」，
 *                         且不超过待拣量。nCapacity=0（下游全忙）时整流不释放并置 bBlocked。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能
// [IN   ] bTrigger     : BOOL ｜ 释放请求（人工或定时）
// [IN   ] nPending     : INT ｜ 当前待拣订单行数
// [IN   ] nFreeStations: INT ｜ 下游空闲打包/复核工位数
// [IN   ] nPerStation  : INT ｜ 每工位一次可承接的订单数
// [IN   ] nMinBatch    : INT ｜ 最小释放批量（低于此不释放，避免碎波次）
// [IN   ] nShiftLimit  : INT ｜ 本班释放上限（0 = 不限）
// [IN   ] nReleasedYtd : INT ｜ 本班已释放累计（由上层回写）
// [OUT  ] nReleased    : INT ｜ 本次释放数量
// [OUT  ] nRemaining   : INT ｜ 释放后待拣量
// [OUT  ] bBlocked     : BOOL ｜ 有请求但下游无空闲工位
// [OUT  ] bBelowBatch  : BOOL ｜ 有请求但不足最小批量
// [OUT  ] bLimitHit    : BOOL ｜ 已达本班上限
// [OUT  ] rFillPct     : REAL ｜ 本次批次对下游容量的填充率（0~1）
// 调用示例 / usage: fbWave(bEn := TRUE, bTrigger := bReleaseReq, nPending := nOrderPool,
//   nFreeStations := nFreePack, nPerStation := 20, nMinBatch := 15, nShiftLimit := 800,
//   nReleasedYtd := nShiftRel);
//   IF fbWave.bBlocked THEN bHoldRelease := TRUE; END_IF
// 扫描周期 / scan:  每周期调用；bTrigger 建议由上层做沿展宽（保持到处理完成）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_OrderWaveRelease
VAR_INPUT
    bEn           : BOOL;
    bTrigger      : BOOL;
    nPending      : INT;
    nFreeStations : INT;
    nPerStation   : INT;
    nMinBatch     : INT;
    nShiftLimit   : INT;
    nReleasedYtd  : INT;
END_VAR
VAR_OUTPUT
    nReleased   : INT;
    nRemaining  : INT;
    bBlocked    : BOOL;
    bBelowBatch : BOOL;
    bLimitHit   : BOOL;
    rFillPct    : REAL;
END_VAR
VAR
    nCap   : INT;
    nWant  : INT;
    nAllow : INT;
    nPer   : INT;
    nMin   : INT;
END_VAR

nReleased := 0;
nRemaining := nPending;
bBlocked := FALSE;
bBelowBatch := FALSE;
bLimitHit := FALSE;
rFillPct := 0.0;

IF NOT bEn THEN
    RETURN;
END_IF;

IF nPending < 0 THEN
    nRemaining := 0;
    RETURN;
END_IF;

IF NOT bTrigger THEN
    RETURN;
END_IF;

(* 本班上限 *)
IF (nShiftLimit > 0) AND (nReleasedYtd >= nShiftLimit) THEN
    bLimitHit := TRUE;
    RETURN;
END_IF;

nPer := nPerStation;
IF nPer < 1 THEN
    nPer := 1;
END_IF;
nMin := nMinBatch;
IF nMin < 1 THEN
    nMin := 1;
END_IF;

nCap := nFreeStations * nPer;
IF nCap <= 0 THEN
    bBlocked := TRUE;                              (* 下游全忙，放出去只会堆通道 *)
    RETURN;
END_IF;

IF nPending < nMin THEN
    bBelowBatch := TRUE;                           (* 不足一批，攒着 *)
    RETURN;
END_IF;

nWant := nCap;
IF (nShiftLimit > 0) AND ((nReleasedYtd + nWant) > nShiftLimit) THEN
    nAllow := nShiftLimit - nReleasedYtd;
    IF nAllow < nWant THEN
        nWant := nAllow;
    END_IF;
END_IF;
IF nWant > nPending THEN
    nWant := nPending;
END_IF;
IF nWant < 0 THEN
    nWant := 0;
END_IF;

nReleased := nWant;
nRemaining := nPending - nWant;

IF nCap > 0 THEN
    rFillPct := INT_TO_REAL(nWant) / INT_TO_REAL(nCap);
    IF rFillPct > 1.0 THEN
        rFillPct := 1.0;
    END_IF;
END_IF;

END_FUNCTION_BLOCK
