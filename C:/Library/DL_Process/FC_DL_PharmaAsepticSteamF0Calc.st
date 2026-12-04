(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaAsepticSteamF0Calc
 * 类型 (Type)           : FC（纯状态推进，调用方持有累计值）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药·无菌灌装（湿热灭菌）
 * 功能 (Function)       :
 *   湿热灭菌 F0 值累积：F0 = Σ Δt(min) × 10^((T−121.1)/10)，以 121.1 ℃ 为参比、
 *   z = 10 ℃。胶塞、器具、管路在线灭菌（SIP）的放行判据是 F0 ≥ 12 min，不是"到温
 *   计时 30 min"。
 *   ① 参比温度必须是 121.1 ℃ 而不是 121 ℃：0.1 ℃ 差在 121 ℃ 附近约 2.3% 的速率差，
 *      长周期灭菌会累积成可观的 F0 偏差（审计常查这一点）；
 *   ② 与干热 FH 件的差别不只是参比：z 由 20 变 10，速率对温度更敏感，探头滞后
 *      （套管内温度滞后 20~40 s）对 F0 的影响远大于对 FH 的影响，故本件把
 *      "有效灭菌时间"与"到温时间"分开输出；
 *   ③ 温度超量程或时间步非正一律不累加并置 bBad，避免断线读数把 F0 拉满。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《中国药典》2020 版四部通则
 *                         1421（湿热灭菌法 F0 定义）、ISO 17665-1:2006 第 8 章
 *                         （湿热灭菌确认）、PDA TR1（湿热灭菌验证）第 3 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 按固定周期调用，dt_min 必须与任务周期一致
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rTempC    : REAL ｜ 灭菌腔体温控点温度（℃），有效域 0..140
// [IN ] rDtMin    : REAL ｜ 本次扫描代表时间（min），1 s 周期填 0.016667
// [IN ] rF0In     : REAL ｜ 调用方持有的累计 F0（min），首次填 0
// [IN ] rF0Target : REAL ｜ 目标 F0（min），常规 12.0
// [IN ] rHoldC    : REAL ｜ 判定"有效灭菌"的温度下限（℃），常规 110
// [OUT] rF0Out    : REAL ｜ 累加后的 F0（min）
// [OUT] rRate     : REAL ｜ 本扫描速率因子 10^((T−121.1)/10)
// [OUT] rHoldMin  : REAL ｜ 本次扫描落在有效灭菌温度内的时间（min）
// [OUT] bReached  : BOOL ｜ 已达目标
// [OUT] bBad      : BOOL ｜ 温度越量程 / 时间步非正
// [RET] 成功      : BOOL
// 计算口径 / formula: F0_out = F0_in + Δt × 10^((T−121.1)/10)；10^x = EXP(x·LN10)
// 调用示例 / usage:
//   bOk := FC_DL_PharmaAsepticSteamF0Calc(rTempC := rT, rDtMin := 0.016667,
//            rF0In := rAcc, rF0Target := 12.0, rHoldC := 110.0,
//            rF0Out => rAcc, rRate => rR, rHoldMin => rH, bReached => bDone, bBad => bB);
// 扫描周期 / scan:  放在 1 s 周期任务中；累计值由调用方保持（本件无内部状态）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；兼容各平台 EXP 实现
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaAsepticSteamF0Calc : BOOL
VAR_INPUT
    rTempC    : REAL;     // 温度 / Temperature
    rDtMin    : REAL;     // 时间步 / Step in minutes
    rF0In     : REAL;     // 累计输入 / F0 in
    rF0Target : REAL;     // 目标 / Target
    rHoldC    : REAL;     // 有效温度下限 / Hold threshold
END_VAR
VAR_OUTPUT
    rF0Out    : REAL;     // 累计输出 / F0 out
    rRate     : REAL;     // 速率因子 / Rate factor
    rHoldMin  : REAL;     // 有效灭菌时间 / Effective hold time
    bReached  : BOOL;     // 达标 / Reached
    bBad      : BOOL;     // 坏值 / Bad input
END_VAR
VAR
    rExp      : REAL;     // 指数 / Exponent
END_VAR
VAR CONSTANT
    DL_REF_C  : REAL := 121.1;     // 参比温度 / Reference temperature
    DL_Z_C    : REAL := 10.0;      // z 值 / z value
    DL_LN10   : REAL := 2.302585;  // ln10
    DL_T_MIN  : REAL := 0.0;       // 量程下限 / Range low
    DL_T_MAX  : REAL := 140.0;     // 量程上限 / Range high
END_VAR

FC_DL_PharmaAsepticSteamF0Calc := FALSE;
rF0Out := rF0In;
rRate := 0.0;
rHoldMin := 0.0;
bReached := FALSE;
bBad := FALSE;

// 段 1｜时间步校验
IF rDtMin <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜温度量程校验：断线顶上限会让 F0 一扫描冲高，必须拒绝
IF (rTempC < DL_T_MIN) OR (rTempC > DL_T_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜速率因子：121.1 ℃ 附近 1.0，每升 1 ℃ 约 ×1.26
rExp := (rTempC - DL_REF_C) / DL_Z_C * DL_LN10;
rRate := EXP(rExp);

// 段 4｜累加；有效灭菌时间单列，供"到温即计时"的合规说明使用
rF0Out := rF0In + rDtMin * rRate;
IF rTempC >= rHoldC THEN
    rHoldMin := rDtMin;
END_IF;

bReached := (rF0Out >= rF0Target);

FC_DL_PharmaAsepticSteamF0Calc := TRUE;
END_FUNCTION
