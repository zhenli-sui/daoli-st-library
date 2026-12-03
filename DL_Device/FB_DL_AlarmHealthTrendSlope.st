(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmHealthTrendSlope
 * 类型 (Type)           : FB（健康度趋势斜率：滑动窗最小二乘 → 退化预警）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       : 健康度评分本身是慢变量，单点比较没有意义（今天 92、
 *                         昨天 94 说明不了什么），必须看趋势斜率。用首尾差算
 *                         斜率会被端点噪声带偏，本件用滑动窗最小二乘拟合，输出
 *                         每样本斜率与"按当前斜率还剩多少样本到 0"的预测，并
 *                         在窗内样本不足时明确置 bReady=FALSE（不给假结论）。
 *                         现场价值：把"设备在慢慢变差"量化成可排产的时间窗，
 *                         而不是等健康度掉到阈值才动。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据最小二乘线性回归与设备
 *                         退化趋势预测（ISO 13374 状态监测框架）独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 每周期（或每班）采样一次健康度，写入环形缓冲；
 *                         窗长 4~64，样本数达窗长才输出斜率（bReady=TRUE）。
 *                         斜率单位 = 健康度分/样本；预测剩余样本 = 当前值 /
 *                         |斜率|（斜率为正或近零时不预测，返回 0）。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rHealth   : REAL ｜ 当前健康度（0~100）
// [IN   ] nWin      : INT  ｜ 窗长（样本数）4~64
// [IN   ] bSample   : BOOL ｜ 采样触发（上升沿写入一个样本）
// [IN   ] rSlopeThr : REAL ｜ 退化判据（分/样本，正数），建议 0.2
// [IN   ] bReset    : BOOL ｜ 清空缓冲
// [OUT  ] rSlope    : REAL ｜ 拟合斜率（分/样本，负=退化）
// [OUT  ] rAvg      : REAL ｜ 窗内均值
// [OUT  ] rRemainSamples : REAL ｜ 按当前斜率到 0 的剩余样本数（0=不预测）
// [OUT  ] bDegrading: BOOL ｜ 退化速率超阈值
// [OUT  ] bReady    : BOOL ｜ 样本足够，斜率可信
// [OUT  ] nFill     : INT  ｜ 当前有效样本数
// 调用示例 / usage: fbTrend(rHealth := rHealthScore, nWin := 24,
//     bSample := bShiftTick, rSlopeThr := 0.2, bReset := FALSE);
//   IF fbTrend.bReady AND fbTrend.bDegrading THEN 提前排产检修 END_IF
// 扫描周期 / scan:   有状态（环形缓冲）；建议 1min~1h 采样一次，采样沿触发写入
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmHealthTrendSlope
VAR_INPUT
    rHealth   : REAL;
    nWin      : INT;
    bSample   : BOOL;
    rSlopeThr : REAL;
    bReset    : BOOL;
END_VAR
VAR_OUTPUT
    rSlope         : REAL;
    rAvg           : REAL;
    rRemainSamples : REAL;
    bDegrading     : BOOL;
    bReady         : BOOL;
    nFill          : INT;
END_VAR
VAR
    aBuf     : ARRAY[0..63] OF REAL;
    nHead    : INT;
    nCount   : INT;
    bSampPrev: BOOL;
    i        : INT;
    k        : INT;
    nIdx     : INT;
    rX       : REAL;
    rY       : REAL;
    rSumX    : REAL;
    rSumY    : REAL;
    rSumXY   : REAL;
    rSumXX   : REAL;
    rN       : REAL;
    rDen     : REAL;
END_VAR

(* 1) 复位 *)
IF bReset THEN
    nHead := 0;
    nCount := 0;
    bReady := FALSE;
    rSlope := 0.0;
    rAvg := 0.0;
    rRemainSamples := 0.0;
    bDegrading := FALSE;
END_IF

(* 2) 采样沿写入环形缓冲 *)
IF bSample AND NOT bSampPrev THEN
    aBuf[nHead] := rHealth;
    nHead := nHead + 1;
    IF nHead > 63 THEN
        nHead := 0;
    END_IF
    IF nCount < 64 THEN
        nCount := nCount + 1;
    END_IF
END_IF
bSampPrev := bSample;

(* 3) 有效窗长 *)
nFill := nCount;
IF nWin < 4 THEN
    nWin := 4;
END_IF
IF nWin > 64 THEN
    nWin := 64;
END_IF

IF nCount >= nWin THEN
    (* 4) 取最近 nWin 个样本（按时间顺序），最小二乘 *)
    rSumX := 0.0;
    rSumY := 0.0;
    rSumXY := 0.0;
    rSumXX := 0.0;
    rN := INT_TO_REAL(nWin);
    FOR k := 0 TO nWin - 1 DO
        nIdx := nHead - nWin + k;
        WHILE nIdx < 0 DO
            nIdx := nIdx + 64;
        END_WHILE
        rX := INT_TO_REAL(k);
        rY := aBuf[nIdx];
        rSumX := rSumX + rX;
        rSumY := rSumY + rY;
        rSumXY := rSumXY + rX * rY;
        rSumXX := rSumXX + rX * rX;
    END_FOR

    rAvg := rSumY / rN;
    rDen := rN * rSumXX - rSumX * rSumX;
    IF ABS(rDen) > 0.0001 THEN
        rSlope := (rN * rSumXY - rSumX * rSumY) / rDen;
    ELSE
        rSlope := 0.0;
    END_IF
    bReady := TRUE;

    (* 5) 退化判据与剩余样本预测（仅负斜率才预测） *)
    IF rSlope < (0.0 - rSlopeThr) THEN
        bDegrading := TRUE;
        IF ABS(rSlope) > 0.0001 THEN
            rRemainSamples := rAvg / ABS(rSlope);
        END_IF
    ELSE
        bDegrading := FALSE;
        rRemainSamples := 0.0;
    END_IF
ELSE
    (* 样本不足：明确不给结论 *)
    bReady := FALSE;
    rSlope := 0.0;
    rAvg := 0.0;
    rRemainSamples := 0.0;
    bDegrading := FALSE;
END_IF

END_FUNCTION_BLOCK
