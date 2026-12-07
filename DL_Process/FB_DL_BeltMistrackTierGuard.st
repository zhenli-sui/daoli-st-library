(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BeltMistrackTierGuard
 * 类型 (Type)           : FB（矿山：皮带跑偏三级处置与拉绳优先）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山选矿输送
 * 功能 (Function)       : 跑偏开关一般两级：一级轻偏（提醒/降速），二级重偏（停机）。
 *                         现场真正的风险在于"二级开关动作后皮带已磨边"，因此必须在
 *                         一级就给出纠偏动作；而拉绳开关是人身保护，优先级最高，
 *                         一旦动作必须立即停机且不得被跑偏逻辑"降级"为仅报警。
 *                         本件把三路信号按优先级仲裁（拉绳 > 二级跑偏 > 一级跑偏），
 *                         一级跑偏需持续确认才动作（防物料冲击瞬时顶偏），停机后
 *                         锁存并要求人工复位——皮带跑偏自动复位会导致反复启停磨边。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据带式输送机跑偏开关两级设置
 *                         与拉绳急停优先的通行安全联锁要求独立实现；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : nLevel 0 正常 / 1 预警（降速） / 2 停机。
 *                         bStopLatch 需 bReset 才清除，且拉绳未复位时复位无效
 *                         （防止"按复位就把人还在设备上的状态清掉"）。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable      : BOOL ｜ 使能
// [IN   ] bSw1         : BOOL ｜ 一级跑偏开关（轻偏）
// [IN   ] bSw2         : BOOL ｜ 二级跑偏开关（重偏）
// [IN   ] bPullCord    : BOOL ｜ 拉绳开关（TRUE=已拉）
// [IN   ] nConfirmMs   : INT  ｜ 一级跑偏确认时间（ms）
// [IN   ] nCycleMs     : INT  ｜ 任务周期（ms）
// [IN   ] bReset       : BOOL ｜ 人工复位
// [OUT  ] nLevel       : INT  ｜ 0 正常 / 1 预警 / 2 停机
// [OUT  ] bStopLatch  : BOOL ｜ 停机锁存
// [OUT  ] bSlowDown   : BOOL ｜ 请求降速
// [OUT  ] nTripCount  : DINT ｜ 停机次数
// [OUT  ] nWarnMs     : DINT ｜ 一级跑偏累计毫秒（本次）
// [OUT  ] bPullActive : BOOL ｜ 拉绳仍处于拉下状态
// 调用示例 / usage:
//   fbMs(bEnable := TRUE, bSw1 := bSwLight, bSw2 := bSwHeavy, bPullCord := bRope,
//        nConfirmMs := 800, nCycleMs := 50, bReset := bAckRope AND bAckSw);
//   bBeltRun := NOT fbMs.bStopLatch;
// 扫描周期 / scan:   50 ms 调用；确认时间按周期累加
// 运行环境 / env:   IEC 61131-3 标准 ST；纯布尔逻辑，跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_BeltMistrackTierGuard
VAR_INPUT
    bEnable    : BOOL;
    bSw1       : BOOL;
    bSw2       : BOOL;
    bPullCord  : BOOL;
    nConfirmMs : INT := 800;
    nCycleMs   : INT := 50;
    bReset     : BOOL;
END_VAR
VAR_OUTPUT
    nLevel      : INT;
    bStopLatch  : BOOL;
    bSlowDown   : BOOL;
    nTripCount  : DINT;
    nWarnMs     : DINT;
    bPullActive : BOOL;
END_VAR
VAR
    nHoldMs     : DINT;
    bPrevStop   : BOOL;
END_VAR

bPullActive := bPullCord;
bSlowDown := FALSE;

IF (NOT bEnable) OR (nCycleMs < 1) THEN
    nLevel := 0;
    RETURN;
END_IF

// 复位只在"现场已复位"时有效：拉绳还在、二级开关还压着时不许复位
IF bReset AND (NOT bPullCord) AND (NOT bSw2) THEN
    bStopLatch := FALSE;
END_IF

// 优先级 1：拉绳（人身保护），无延时、不可屏蔽
IF bPullCord THEN
    nLevel := 2;
    bSlowDown := FALSE;
    IF NOT bStopLatch THEN
        bStopLatch := TRUE;
        IF NOT bPrevStop THEN
            nTripCount := nTripCount + 1;
        END_IF
    END_IF
    bPrevStop := bStopLatch;
    RETURN;
END_IF

// 优先级 2：二级跑偏（已磨边风险），同样不延时
IF bSw2 THEN
    nLevel := 2;
    bSlowDown := FALSE;
    IF NOT bStopLatch THEN
        bStopLatch := TRUE;
        IF NOT bPrevStop THEN
            nTripCount := nTripCount + 1;
        END_IF
    END_IF
    bPrevStop := bStopLatch;
    RETURN;
END_IF

// 优先级 3：一级跑偏，需持续确认（物料冲击会瞬时顶偏）
IF bSw1 THEN
    nHoldMs := nHoldMs + nCycleMs;
    nWarnMs := nHoldMs;
    IF nHoldMs >= nConfirmMs THEN
        nLevel := 1;
    ELSE
        nLevel := 0;
    END_IF
    bSlowDown := TRUE;                          // 轻偏即降速，不等确认完成
ELSE
    nHoldMs := 0;
    nWarnMs := 0;
    bSlowDown := FALSE;
END_IF

IF bStopLatch THEN
    nLevel := 2;
    bSlowDown := FALSE;
END_IF

bPrevStop := bStopLatch;

END_FUNCTION_BLOCK
