(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagBumplessFailoverSwitch
 * 类型 (Type)           : FB（双源选择 + 斜坡跟随，跨周期保持）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（冗余信号无扰切换）
 * 功能 (Function)       :
 *   双传感器冗余的「无扰」切换：主表故障时切到副表，输出不是跳过去，而是从当前值
 *   按限定斜率爬向副表值，进入跟踪带后再直跟；主表恢复也不能立刻切回，必须稳定一段。
 *   为什么不能直接跳：这个值往往进 PID 或联锁，跳一下就是一次扰动——执行器猛动、
 *   或者直接把回路打进手动。无扰切换的价值全在「斜率」和「回切稳定窗」这两个参数上。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61511-1 第 11 章（传感器冗余
 *                         与降级运行）、IEC 61508-6 表 B.1（1oo2 结构的诊断与切换）、
 *                         ISA-77.42.01（冗余变送器选择逻辑）；实现自写
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用 TON 与四则运算
 * 接口约定 (Contract)   : rMaxRate 单位「工程量/秒」，按扫描周期换算成每周期步长；
 *                         tStable 是回切前主表必须连续正常的时间；
 *                         双表均故障时输出保持在最后有效值并置 bHold，不输出 0（0 会误触发联锁）
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rPrimary / rSecondary : REAL ｜ 主表 / 副表测量值（同一工程量、同一量程）
// [IN ] bPrimaryFault / bSecondaryFault : BOOL ｜ 各自的故障位（断线/超量程/卡滞）
// [IN ] rMaxRate    : REAL ｜ 输出最大变化率 [工程量/s]
// [IN ] rTrackBand  : REAL ｜ 进入「直跟」的跟踪带
// [IN ] tScanS      : REAL ｜ 扫描周期 [s]，用于把速率折成每周期步长
// [IN ] tStable     : TIME ｜ 回切前主表须连续正常的时长
// [OUT] rOut        : REAL ｜ 无扰输出
// [OUT] nSource     : INT ｜ 1 主表直跟 ｜ 2 副表直跟 ｜ 0 斜坡过渡 ｜ -1 双故障保持
// [OUT] bHold       : BOOL ｜ TRUE = 保持最后有效值
// [OUT] bBothFault  : BOOL ｜ TRUE = 双表故障（需人工介入）
// 调用示例 / usage:
//   fbSel(rPrimary := rT1, rSecondary := rT2, bPrimaryFault := bF1, bSecondaryFault := bF2,
//         rMaxRate := 0.5, rTrackBand := 0.2, tScanS := 0.1, tStable := T#30s);
//   rPv := fbSel.rOut;
// 扫描周期 / 100 ms（与控制任务同周期；tScanS 必须与实际周期一致）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST + TON
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagBumplessFailoverSwitch
VAR_INPUT
    rPrimary        : REAL;
    rSecondary      : REAL;
    bPrimaryFault   : BOOL;
    bSecondaryFault : BOOL;
    rMaxRate        : REAL;
    rTrackBand      : REAL;
    tScanS          : REAL;
    tStable         : TIME;
END_VAR
VAR_OUTPUT
    rOut       : REAL;
    nSource    : INT;
    bHold      : BOOL;
    bBothFault : BOOL;
END_VAR
VAR
    tonStable : TON;
    bInit     : BOOL;
    bPrimOk   : BOOL;
    bSecOk    : BOOL;
    rTarget   : REAL;
    rStep     : REAL;
    rDelta    : REAL;
END_VAR

// 段 1｜首次调用：用主表（或副表）初值，不做斜坡，避免从 0 爬
IF NOT bInit THEN
    IF NOT bPrimaryFault THEN
        rOut := rPrimary;
    ELSE
        rOut := rSecondary;
    END_IF;
    bInit := TRUE;
END_IF;

bPrimOk := NOT bPrimaryFault;
bSecOk := NOT bSecondaryFault;
bBothFault := bPrimaryFault AND bSecondaryFault;

// 段 2｜回切稳定窗：主表连续正常满 tStable 才认为可回切
tonStable(IN := bPrimOk, PT := tStable);

// 段 3｜每周期最大步长（速率×周期；周期非法时按 0 处理，宁可不动也不猛跳）
IF tScanS > 0.0 THEN
    rStep := ABS(rMaxRate) * tScanS;
ELSE
    rStep := 0.0;
END_IF;

// 段 4｜选择目标与直跟/过渡判定
bHold := FALSE;
IF bBothFault THEN
    nSource := -1;
    bHold := TRUE;         // 保持最后有效值
ELSIF bPrimOk AND tonStable.Q THEN
    // 主表可用且已稳定：目标为主表
    rTarget := rPrimary;
    rDelta := rTarget - rOut;
    IF ABS(rDelta) <= rTrackBand THEN
        rOut := rTarget;
        nSource := 1;
    ELSE
        IF rDelta > 0.0 THEN
            rOut := rOut + MIN(rDelta, rStep);
        ELSE
            rOut := rOut - MIN(-rDelta, rStep);
        END_IF;
        nSource := 0;
    END_IF;
ELSIF bSecOk THEN
    // 副表可用：目标为副表
    rTarget := rSecondary;
    rDelta := rTarget - rOut;
    IF ABS(rDelta) <= rTrackBand THEN
        rOut := rTarget;
        nSource := 2;
    ELSE
        IF rDelta > 0.0 THEN
            rOut := rOut + MIN(rDelta, rStep);
        ELSE
            rOut := rOut - MIN(-rDelta, rStep);
        END_IF;
        nSource := 0;
    END_IF;
ELSE
    // 主表故障但未稳定、副表也故障
    nSource := -1;
    bHold := TRUE;
END_IF;
END_FUNCTION_BLOCK
