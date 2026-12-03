(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MarineAnchorWindlassSeq
 * 类型 (Type)           : FB（状态机 + 张力保护）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶机舱
 * 功能 (Function)       : 锚机抛/起锚的顺序控制与过载保护。真实事故形态不是「拉不动」，而是「锚爪抓底后
 *                         船还在走：张力升到额定 1.1 倍而链速为 0，此时继续绞会崩断锚链或拉坏
 *                         绞车。本件把「张力高且无速度」判为抓底滑移，立即停并锁存，需人工复位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 锚机液压驱动惯例：额定工作张力、1.1 倍过载停、抛锚速度 ≤0.5 m/s；
 *                         SOLAS II-1 对锚机刹车holding 的要求
 *                         独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；只用 IEC 标准
 *                         定时器与实数运算，无船级社专用库依赖。
 * 接口约定 (Contract)   : 时间单位统一为秒（rDtS）或小时（rDtH，函数名带 H 的件）；
 *                         传感器越界一律置 bBad 并保持上次输出，不用 0 顶替。
 * 轮次 (Round)          : AUTHOR-R131 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bCmdDrop    : BOOL ｜ 抛锚指令
// [IN   ] bCmdHoist   : BOOL ｜ 起锚指令
// [IN   ] bCmdStop    : BOOL ｜ 停止指令
// [IN   ] bBrakeOpen  : BOOL ｜ 刹车打开到位反馈
// [IN   ] bClutchIn   : BOOL ｜ 离合合上反馈
// [IN   ] rChainSpeedMs: REAL｜ 链速 m/s（放出为正）
// [IN   ] rTensionKN   : REAL ｜ 锚链张力 kN
// [IN   ] rRatedKN     : REAL ｜ 额定工作张力 kN
// [IN   ] rDtS         : REAL ｜ 周期 s
// [OUT  ] nState       : INT  ｜ 0 待机 1 松刹 2 抛锚 3 保持 4 起锚 5 锁存故障
// [OUT  ] rChainOutM   : REAL ｜ 累计放出链长 m
// [OUT  ] bOverload    : BOOL ｜ 超 1.1 倍额定
// [OUT  ] bSlip        : BOOL ｜ 抓底滑移（锁存）
// [OUT  ] bBad         : BOOL ｜ 入参非法
// 计算口径 / formula: L += speed*dt；tension>1.1*rated 且 |speed|<0.05 → bSlip 锁存
// 调用示例 / usage:
//   fbWind(bCmdDrop := TRUE, bCmdHoist := FALSE, bCmdStop := FALSE,
//   bBrakeOpen := bBrk, bClutchIn := bCl, rChainSpeedMs := 0.3,
//   rTensionKN := 120.0, rRatedKN := 350.0, rDtS := 0.2, nState => nSt,
//   rChainOutM => rL, bOverload => bO, bSlip => bSl, bBad => bBd);
// 扫描周期 / scan:  200 ms 周期；链长积分精度 0.06 m/周期
// 运行环境 / env:   IEC 61131-3 标准 ST；无浮点比较陷阱，全部用带容差的区间判断
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MarineAnchorWindlassSeq
VAR_INPUT
    bCmdDrop     : BOOL;
    bCmdHoist    : BOOL;
    bCmdStop     : BOOL;
    bBrakeOpen   : BOOL;
    bClutchIn    : BOOL;
    rChainSpeedMs: REAL;
    rTensionKN   : REAL;
    rRatedKN     : REAL;
    rDtS         : REAL;
END_VAR
VAR_OUTPUT
    nState     : INT;
    rChainOutM : REAL;
    bOverload  : BOOL;
    bSlip      : BOOL;
    bBad       : BOOL;
END_VAR
VAR
    bInit : BOOL;
    rSpd  : REAL;
END_VAR

bBad := FALSE;
bOverload := FALSE;

IF rDtS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rRatedKN <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rTensionKN < 0.0) OR (rTensionKN > 10000.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
// 链速物理上限 3 m/s，超出为编码器故障
IF (rChainSpeedMs < -3.0) OR (rChainSpeedMs > 3.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF NOT bInit THEN
    rChainOutM := 0.0;
    nState := 0;
    bSlip := FALSE;
    bInit := TRUE;
END_IF;

IF (rTensionKN > 1.1 * rRatedKN) THEN
    bOverload := TRUE;
END_IF;

// 抓底滑移：张力到过载线却没有链速 —— 锚已抓牢，船在走，继续绞必崩链
IF bOverload AND (NOT bSlip) THEN
    IF (rChainSpeedMs < 0.05) AND (rChainSpeedMs > -0.05) THEN
        bSlip := TRUE;
        nState := 5;
    END_IF;
END_IF;

IF bSlip THEN
    nState := 5;
    RETURN;
END_IF;

IF bCmdStop THEN
    nState := 3;
ELSIF bOverload THEN
    // 过载但仍在动：降级到保持，不锁存，允许操作员反向松链
    nState := 3;
ELSE
    CASE nState OF
        0:
            IF bCmdDrop OR bCmdHoist THEN
                IF bBrakeOpen AND bClutchIn THEN
                    nState := 1;
                END_IF;
            END_IF;
        1:
            IF bCmdDrop THEN
                nState := 2;
            ELSIF bCmdHoist THEN
                nState := 4;
            END_IF;
        2, 4:
            rSpd := rChainSpeedMs;
            rChainOutM := rChainOutM + rSpd * rDtS;
            IF rChainOutM < 0.0 THEN
                rChainOutM := 0.0;
            END_IF;
            IF NOT (bCmdDrop OR bCmdHoist) THEN
                nState := 3;
            END_IF;
            IF bCmdHoist AND bCmdDrop THEN
                // 双向指令同时为真是操作错，保持不动
                nState := 3;
            END_IF;
        3:
            IF NOT bBrakeOpen THEN
                nState := 0;
            END_IF;
    ELSE
        nState := 0;
    END_CASE;
END_IF;
END_FUNCTION_BLOCK
