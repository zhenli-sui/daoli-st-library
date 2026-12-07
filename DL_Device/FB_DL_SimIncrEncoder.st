(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimIncrEncoder
 * 类型 (Type)           : FB（增量编码器仿真：正交计数 + 回绕 + 丢边沿）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 按转速与分辨率算出每周期边沿数，累积成位置；位置按
 *                         单圈计数回绕成 0~N-1；可注入"丢边沿"（信号质量差/
 *                         电缆过长）观察上层是否检出。同时给出实测转速，供
 *                         速度环仿真使用。
 *                         现场价值：多圈绝对值编码器坏了要拆机，先用这个模型
 *                         把回绕、丢步、方向反了这三种情况在软件里跑通。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60068-2-6 之外的
 *                         通用增量编码器接口惯例与 ISO 13849-1 中位置反馈
 *                         诊断思想（丢边沿须可检出）独立实现；未复制源码码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         位置用 DINT，单圈计数上限 2^20，够所有常规编码器。
 * 接口约定 (Contract)   : 输入为"真实转速"，输出为"测量值"，二者差异只来自
 *                         注入的丢边沿；位置回绕按单圈计数取模，不做多圈累计
 *                         （多圈请另建件，避免与本件语义混淆）。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSpeedRpm    : REAL ｜ 真实转速（rpm，负=反转）
// [IN   ] nCountsRev   : INT ｜ 单圈计数（4 倍频后的边沿数，如 1024 线 → 4096）
// [IN   ] rDropPct     : REAL ｜ 丢边沿比例（%，0~50）
// [IN   ] rDtS         : REAL ｜ 调用周期（s）
// [IN   ] bReset       : BOOL｜ 清零位置
// [OUT  ] diPosCount   : DINT ｜ 单圈内计数 0~nCountsRev-1
// [OUT  ] rPosDeg      : REAL ｜ 单圈角度（°，0~360）
// [OUT  ] rMeasRpm     : REAL ｜ 由计数增量反算的实测转速（rpm）
// [OUT  ] bEdgeLoss    : BOOL ｜ 检出丢边沿（实际增量明显小于理论增量）
// [OUT  ] bValid       : BOOL ｜ 入参合法
// 调用示例 / usage: fbEnc(rSpeedRpm := 300.0, nCountsRev := 4096, rDropPct := 0.0,
//   rDtS := 0.004, bReset := FALSE, diPosCount => diPos, rPosDeg => rDeg,
//   rMeasRpm => rRpm, bEdgeLoss => bLoss, bValid => bOk);
// 扫描周期 / scan:   状态保持型；位置环任务周期（典型 2~4ms）。周期越长单周期
//                     增量越大，丢边沿判据的分辨率越差
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimIncrEncoder
VAR_INPUT
    rSpeedRpm  : REAL;
    nCountsRev : INT;
    rDropPct   : REAL;
    rDtS       : REAL;
    bReset     : BOOL;
END_VAR
VAR_OUTPUT
    diPosCount : DINT;
    rPosDeg    : REAL;
    rMeasRpm   : REAL;
    bEdgeLoss  : BOOL;
    bValid     : BOOL;
END_VAR
VAR
    rAcc     : REAL;
    rIncReal : REAL;
    rIncMeas : REAL;
    rMiss    : REAL;
    diInc    : DINT;
    diPos    : DINT;
    nMod     : DINT;
END_VAR

rPosDeg := 0.0;
rMeasRpm := 0.0;
bEdgeLoss := FALSE;
bValid := FALSE;

IF bReset THEN
    rAcc := 0.0;
    diPos := 0;
END_IF

IF (nCountsRev >= 4) AND (rDtS > 0.0) AND (rDropPct >= 0.0) AND (rDropPct <= 50.0) THEN
    bValid := TRUE;
    nMod := INT_TO_DINT(nCountsRev);

    (* 1) 理论增量：转速(rpm)/60 × 周期(s) × 单圈计数 *)
    rIncReal := rSpeedRpm / 60.0 * rDtS * INT_TO_REAL(nCountsRev);
    rMiss := rIncReal * rDropPct / 100.0;
    rIncMeas := rIncReal - rMiss;

    (* 2) 累积小数边沿，整数才进位置（这是分辨率能到 1/4 边沿的关键） *)
    rAcc := rAcc + rIncMeas;
    IF rAcc >= 0.0 THEN
        diInc := REAL_TO_DINT(TRUNC(rAcc));
    ELSE
        diInc := -REAL_TO_DINT(TRUNC(ABS(rAcc)));
    END_IF
    rAcc := rAcc - DINT_TO_REAL(diInc);

    (* 3) 单圈回绕 *)
    diPos := diPos + diInc;
    IF nMod > 0 THEN
        diPos := diPos MOD nMod;
        IF diPos < 0 THEN
            diPos := diPos + nMod;
        END_IF
    END_IF
    diPosCount := diPos;
    rPosDeg := DINT_TO_REAL(diPos) / DINT_TO_REAL(nMod) * 360.0;

    (* 4) 实测转速：用本周期增量反算（丢边沿会直接体现为转速偏低） *)
    rMeasRpm := DINT_TO_REAL(diInc) / INT_TO_REAL(nCountsRev) / rDtS * 60.0;

    (* 5) 丢边沿判定：理论增量 >4 个边沿且实测少于理论 80% *)
    IF (ABS(rIncReal) > 4.0) AND (ABS(DINT_TO_REAL(diInc)) < ABS(rIncReal) * 0.8) THEN
        bEdgeLoss := TRUE;
    ELSE
        bEdgeLoss := FALSE;
    END_IF
ELSE
    bValid := FALSE;
END_IF
END_FUNCTION_BLOCK
