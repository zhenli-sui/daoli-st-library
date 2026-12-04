(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmConsecutiveTripEscalate
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·重复跳机
 * 功能 (Function)       :
 *   "连续跳机"计数与升级：跳机后未稳定运行足够时长就再次跳机，计数累加；
 *   稳定运行超过阈值才清零。三次即锁定，必须人工复位。没有"稳定运行清零"这一条，
 *   计数会把正常停机也累进去，一周后全线锁死；反之若按"任意运行"清零，
 *   抖动设备永远升不了级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60204-1 第 9.4 节
 *                         （故障复位与再启动保护）、ISO 13849-1 诊断覆盖率要求
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 /汇川 / S7-1500；纯整数计时
 * 接口约定 (Contract)   : 稳定运行按"分钟脉冲"累加，避免 TIME 换算出平台差异
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   bTrip      : 跳机信号（上升沿计一次）
//   bRunning   : 运行中
//   bMinutePulse : 每分钟一个脉冲（上层用定时器产生）
//   nStableMin : 清零所需的连续运行分钟数 [1..600]
//   bReset     : 人工复位（清计数与锁定）
// 计算口径 / formula:
//   跳机沿 -> trips+1；运行且达到 nStableMin -> trips=0；trips>=3 -> lockout
// 调用示例 / usage:
//   fbTrip(bTrip := bFault, bRunning := bRun, bMinutePulse := bMin,
//          nStableMin := 30, nTrips => nN, bLockout => bLock);
// 扫描周期 / 每 10..100 ms 调用；分钟脉冲由上层给
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmConsecutiveTripEscalate
VAR_INPUT
    bTrip        : BOOL;
    bRunning     : BOOL;
    bMinutePulse : BOOL;
    nStableMin   : INT;    // [1..600]
    bReset       : BOOL;
END_VAR
VAR_OUTPUT
    nTrips    : INT;     // 连续跳机次数
    nRunMin   : INT;     // 本次连续运行分钟数
    bLockout  : BOOL;    // 三次锁定
    nLevel    : INT;     // 升级等级 0..3
    bEscalate : BOOL;    // 本拍发生升级
END_VAR
VAR
    bPrevTrip  : BOOL;
    bPrevMin   : BOOL;
    nPrevLevel : INT;
END_VAR

// 段 1｜人工复位优先
IF bReset THEN
    nTrips := 0;
    nRunMin := 0;
    bLockout := FALSE;
    nLevel := 0;
    bEscalate := FALSE;
    nPrevLevel := 0;
    bPrevTrip := bTrip;
    bPrevMin := bMinutePulse;
    RETURN;
END_IF;

// 段 2｜稳定运行累加（分钟脉冲上升沿）
IF bMinutePulse AND (NOT bPrevMin) AND bRunning THEN
    IF nRunMin < 32767 THEN
        nRunMin := nRunMin + 1;
    END_IF;
END_IF;
bPrevMin := bMinutePulse;

// 段 3｜清零条件：连续稳定运行达标
IF (nStableMin >= 1) AND (nRunMin >= nStableMin) THEN
    nTrips := 0;
    bLockout := FALSE;
END_IF;

// 段 4｜跳机上升沿
IF bTrip AND (NOT bPrevTrip) THEN
    nRunMin := 0;                       // 跳机即打断稳定运行
    IF nTrips < 32767 THEN
        nTrips := nTrips + 1;
    END_IF;
    IF nTrips >= 3 THEN
        bLockout := TRUE;
    END_IF;
END_IF;
bPrevTrip := bTrip;

// 段 5｜等级与升级沿
IF bLockout THEN
    nLevel := 3;
ELSIF nTrips >= 2 THEN
    nLevel := 2;
ELSIF nTrips >= 1 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;
bEscalate := nLevel > nPrevLevel;
nPrevLevel := nLevel;
END_FUNCTION_BLOCK
