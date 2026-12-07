(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SkidConveyorOccupancyGuard
 * 类型 (Type)           : FB（带状态：工位占用表 + 间距互锁）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车输送滑橇
 * 功能 (Function)       : 滑橇输送的占位与防撞互锁。焊装线的滑橇是"单车一位"的硬
 *                         约束：同一段内两台滑橇同时放行必然追尾，而追尾往往发生在
 *                         放行逻辑与占位信号不同步的时候（前一橇已出段但占位信号因
 *                         接近开关粘住未落）。本件用"占位请求 + 到位确认 + 段间间距"
 *                         三层判断：① 下一段有占位就不放；② 本段占位信号与本段实际
 *                         有橇（工作位信号）不一致时判"占位信号故障"，禁止放行并报警；
 *                         ③ 到位确认丢失超过 nConfirmMs 视为滑橇中途停住，同样禁止
 *                         下游放行。禁止自动复位，必须人工确认后清。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据滑橇输送"一位一橇"互锁与占位信号
 *                         一致性校核的通行做法独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 一台 FB 管一段；段与段之间用下游占位输入串起来，不改全局。
 *                         bStuck 与 bSensorFault 都会锁住 bRelease，须 bReset 上升沿清除。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable         : BOOL ｜ 使能
// [IN   ] bSkidAtStation  : BOOL ｜ 本段工作位有橇
// [IN   ] bOccupiedSig    : BOOL ｜ 本段占位信号
// [IN   ] bDownOccupied   : BOOL ｜ 下游段占位信号
// [IN   ] bAtPosConfirm   : BOOL ｜ 到位确认
// [IN   ] bRunPermit      : BOOL ｜ 线体运行允许
// [IN   ] bReset          : BOOL ｜ 人工复位
// [IN   ] nConfirmMs      : INT   ｜ 到位确认允许丢失时间 ms
// [IN   ] nCycleMs        : INT   ｜ 任务周期 ms
// [OUT  ] bRelease        : BOOL ｜ 放行下游
// [OUT  ] bStuck          : BOOL ｜ 中途停住（锁存）
// [OUT  ] bSensorFault    : BOOL ｜ 占位信号与实际不符（锁存）
// [OUT  ] bDownBlocked    : BOOL ｜ 下游占位，禁放
// [OUT  ] nStuckMs        : DINT ｜ 已失去确认的时长
// [OUT  ] nBlockCount     : DINT ｜ 因下游占位被阻次数
// 调用示例 / usage: fbSeg(bEnable := TRUE, bSkidAtStation := bSkid, bOccupiedSig := bOcc,
//   bDownOccupied := fbNext.bOccupiedSig, bAtPosConfirm := bAtPos, bRunPermit := bRun,
//   bReset := bResetPb, nConfirmMs := 3000, nCycleMs := 50);
//   bReleaseNext := fbSeg.bRelease;
// 扫描周期 / scan:  50 ms 调用；按 nCycleMs 累加，不使用 TON
// 运行环境 / env:   IEC 61131-3 标准 ST；纯布尔与计数逻辑
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SkidConveyorOccupancyGuard
VAR_INPUT
    bEnable        : BOOL;
    bSkidAtStation : BOOL;
    bOccupiedSig   : BOOL;
    bDownOccupied  : BOOL;
    bAtPosConfirm  : BOOL;
    bRunPermit     : BOOL := TRUE;
    bReset         : BOOL;
    nConfirmMs     : INT := 3000;
    nCycleMs       : INT := 50;
END_VAR
VAR_OUTPUT
    bRelease     : BOOL;
    bStuck       : BOOL;
    bSensorFault : BOOL;
    bDownBlocked : BOOL;
    nStuckMs     : DINT;
    nBlockCount  : DINT;
END_VAR
VAR
    bResetPrev : BOOL;
    nOccHoldMs : DINT;
END_VAR

IF NOT bEnable THEN
    bRelease := FALSE;
    nStuckMs := 0;
    bResetPrev := bReset;
    RETURN;
END_IF;

// 人工复位：两个锁存一起清（现场要求在同一次确认里把两类故障都消掉）
IF bReset AND NOT bResetPrev THEN
    bStuck := FALSE;
    bSensorFault := FALSE;
    nStuckMs := 0;
    nOccHoldMs := 0;
END_IF;

// 占位信号与实际橇位不一致，两个方向分别处理：
//  - 报占位但无橇：滑橇刚离开时是正常态，只有持续超过 nConfirmMs 才是开关粘住
//  - 有橇却报空：任何时刻都危险（下游会放行撞上），立即判
IF bOccupiedSig THEN
    nOccHoldMs := nOccHoldMs + nCycleMs;
    IF (NOT bSkidAtStation) AND (nOccHoldMs >= nConfirmMs) THEN
        bSensorFault := TRUE;
    END_IF;
ELSE
    nOccHoldMs := 0;
    IF bSkidAtStation THEN
        bSensorFault := TRUE;
    END_IF;
END_IF;

// 到位确认丢失计时（滑橇中途停住）
IF bSkidAtStation AND NOT bAtPosConfirm THEN
    nStuckMs := nStuckMs + nCycleMs;
    IF nStuckMs >= nConfirmMs THEN
        bStuck := TRUE;
    END_IF;
ELSE
    IF bAtPosConfirm THEN
        nStuckMs := 0;
    END_IF;
END_IF;

bDownBlocked := bDownOccupied;
IF bDownOccupied AND bRelease THEN
    nBlockCount := nBlockCount + 1;
END_IF;

// 放行条件：本段有橇 + 到位 + 下游空 + 无锁存 + 线体允许
IF bSkidAtStation AND bAtPosConfirm AND NOT bDownOccupied AND NOT bStuck
   AND NOT bSensorFault AND bRunPermit THEN
    bRelease := TRUE;
ELSE
    bRelease := FALSE;
END_IF;

bResetPrev := bReset;
END_FUNCTION_BLOCK
