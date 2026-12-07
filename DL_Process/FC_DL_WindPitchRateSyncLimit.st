(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindPitchRateSyncLimit
 * 类型 (Type)           : FC（风电：变桨速率限幅与三叶片同步监督）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       : 三叶片独立变桨时，若某一叶片速率滞后，会出现"桨距角
 *                         不同步"——轻则载荷不均、重则单叶片超速。本件先按
 *                         速率上限对本周期目标角做限幅（每个叶片各自限幅），
 *                         再算三叶片之间的最大同步偏差，超差即报警并给出滞后
 *                         叶片号。限幅必须在同步判定之前做，否则限幅本身造成
 *                         的偏差会被误判为机械故障。
 *                         现场价值：区分"指令限幅导致的瞬时不同步"与"真实机械
 *                         滞后"，避免误停机。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据变桨速率限制与三叶片同步
 *                         监督（先限幅后比对）与 GB/T 18451.1 载荷控制要求
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 角度 °（0 = 顺桨位附近，按现场定义）；速率上限
 *                         °/s；周期 s。同步偏差 = max(角) − min(角)。
 *                         滞后叶片按"偏差最大者与中值之差"定位。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aPitchNow  : ARRAY[0..2] OF REAL ｜ 三叶片当前桨距角（°）
// [IN   ] aPitchPrev : ARRAY[0..2] OF REAL ｜ 上周期角度（°）
// [IN   ] rRateMax   : REAL ｜ 允许最大变桨速率（°/s），典型 5~10
// [IN   ] rDtSec     : REAL ｜ 调用周期（s）
// [IN   ] rSyncTol   : REAL ｜ 同步偏差容限（°），典型 0.5~1.5
// [OUT  ] aPitchOut  : ARRAY[0..2] OF REAL ｜ 限幅后角度（°）
// [OUT  ] rRateMaxAct: REAL ｜ 本周期实际最大速率（°/s）
// [OUT  ] rSyncDev   : REAL ｜ 三叶片最大同步偏差（°）
// [OUT  ] nLagBlade  : INT  ｜ 滞后叶片号 1~3（0 = 无）
// [OUT  ] bRateClip  : BOOL ｜ 有限幅发生（指令被削）
// [OUT  ] bSyncAlarm : BOOL ｜ 同步偏差超容限
// [OUT  ] bValid     : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_WindPitchRateSyncLimit(aPitchNow := aNow,
//     aPitchPrev := aPrev, rRateMax := 8.0, rDtSec := 0.1, rSyncTol := 1.0,
//     aPitchOut => aOut, rRateMaxAct => rR, rSyncDev => rDev,
//     nLagBlade => nLag, bRateClip => bClip, bSyncAlarm => bAlm, bValid => bOk);
// 扫描周期 / scan:   纯函数；随变桨控制周期（50~200ms）调用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_WindPitchRateSyncLimit : INT
VAR_INPUT
    aPitchNow  : ARRAY[0..2] OF REAL;
    aPitchPrev : ARRAY[0..2] OF REAL;
    rRateMax   : REAL;
    rDtSec     : REAL;
    rSyncTol   : REAL;
END_VAR
VAR_OUTPUT
    aPitchOut   : ARRAY[0..2] OF REAL;
    rRateMaxAct : REAL;
    rSyncDev    : REAL;
    nLagBlade   : INT;
    bRateClip   : BOOL;
    bSyncAlarm  : BOOL;
    bValid      : BOOL;
END_VAR
VAR
    i        : INT;
    rStep    : REAL;
    rDelta   : REAL;
    rMaxA    : REAL;
    rMinA    : REAL;
    rMid     : REAL;
    rSum     : REAL;
    rGap     : REAL;
END_VAR

FC_DL_WindPitchRateSyncLimit := 0;
rRateMaxAct := 0.0;
rSyncDev := 0.0;
nLagBlade := 0;
bRateClip := FALSE;
bSyncAlarm := FALSE;
bValid := FALSE;
FOR i := 0 TO 2 DO
    aPitchOut[i] := 0.0;
END_FOR

IF (rRateMax > 0.0) AND (rDtSec > 0.0) AND (rSyncTol > 0.0) THEN

    (* 1) 单周期允许的最大步进 *)
    rStep := rRateMax * rDtSec;

    (* 2) 逐叶片限幅（先限幅，后判同步 —— 次序不可颠倒） *)
    FOR i := 0 TO 2 DO
        rDelta := aPitchNow[i] - aPitchPrev[i];
        IF rDelta > rStep THEN
            rDelta := rStep;
            bRateClip := TRUE;
        ELSIF rDelta < (0.0 - rStep) THEN
            rDelta := 0.0 - rStep;
            bRateClip := TRUE;
        END_IF
        aPitchOut[i] := aPitchPrev[i] + rDelta;
        IF ABS(rDelta) / rDtSec > rRateMaxAct THEN
            rRateMaxAct := ABS(rDelta) / rDtSec;
        END_IF
    END_FOR

    (* 3) 同步偏差 = 最大 − 最小 *)
    rMaxA := aPitchOut[0];
    rMinA := aPitchOut[0];
    FOR i := 1 TO 2 DO
        IF aPitchOut[i] > rMaxA THEN
            rMaxA := aPitchOut[i];
        END_IF
        IF aPitchOut[i] < rMinA THEN
            rMinA := aPitchOut[i];
        END_IF
    END_FOR
    rSyncDev := rMaxA - rMinA;
    IF rSyncDev > rSyncTol THEN
        bSyncAlarm := TRUE;
    END_IF

    (* 4) 定位滞后叶片：中值 = 三值和 − 最大 − 最小；离中值最远且偏低者为滞后 *)
    rSum := aPitchOut[0] + aPitchOut[1] + aPitchOut[2];
    rMid := rSum - rMaxA - rMinA;
    rGap := 0.0;
    FOR i := 0 TO 2 DO
        IF (rMid - aPitchOut[i]) > rGap THEN
            rGap := rMid - aPitchOut[i];
            nLagBlade := i + 1;
        END_IF
    END_FOR
    IF NOT bSyncAlarm THEN
        nLagBlade := 0;
    END_IF
    bValid := TRUE;
ELSE
    FC_DL_WindPitchRateSyncLimit := 1;
END_IF

END_FUNCTION
