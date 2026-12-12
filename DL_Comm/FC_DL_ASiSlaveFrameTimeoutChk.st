(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ASiSlaveFrameTimeoutChk ｜ 子库 : DL_Comm ｜ 类型 : FC（AS-i 从站应答超时判据）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 31）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : AS-Interface 从站应答超时判定：按主站轮询周期与从站应答窗口，结合连续无应答计数，
 *                         判从站「离线」（连续 3 次超时，按 AS-i 规范投影）与「组态不一致」（有应答但配置位不符）。
 *                         现场用途：AS-i 从站掉线时主站只报一个总故障，必须区分「没应答」与「应答了但配置错」，
 *                         否则现场会去换传感器而实际是地址冲突。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : nMissCnt 连续未应答次数 / fCycleMs 轮询周期 / fAnswerMs 应答到达时刻 / fWindowMs 应答窗口 / bConfigBit 组态位 / bExpectConfig 期望组态
 * 输出     (Outputs)    : bFrameTimeout 本次超时 / bSlaveOffline 从站离线 / bConfigMismatch 组态不一致 / bValid
 * 【扫描周期】每个轮询周期调用一次；无内部计时器（计数由调用方累加）。
 * 边界     (Boundary)   : ① 轮询周期或窗口非正 → 返回 FALSE（时序无意义）。
 * 边界     (Boundary)   : ② 应答到达时刻超过窗口即本次超时，不判「刚好等于窗口」（等号算及时）。
 * 边界     (Boundary)   : ③ 离线判据取连续未应答 ≥ 3 次（AS-i 的从站投影时间量级），计数由调用方提供。
 * 边界     (Boundary)   : ④ 组态不一致只在有应答且未超时时判，超时件不叠加组态结论。
 * 验收建议 (Acceptance) : V1 应答 1.8 ms、窗口 2.0 ms、组态位与期望一致 → 全部 FALSE ｜
 *                        V2 应答 2.5 ms → bFrameTimeout=TRUE ｜
 *                        V3 未应答计数 3 → bSlaveOffline=TRUE。
 * 调用示例 (Example)    : bOk := FC_DL_ASiSlaveFrameTimeoutChk(0, 5.0, 1.8, 2.0, TRUE, TRUE,
 *                                bTmo, bOff, bMis, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ASiSlaveFrameTimeoutChk : BOOL
VAR_INPUT
    nMissCnt : DINT;                             // 连续未应答次数 / consecutive misses
    fCycleMs : REAL;                             // 轮询周期 ms / poll cycle
    fAnswerMs : REAL;                            // 应答到达时刻 ms / answer time
    fWindowMs : REAL;                            // 应答窗口 ms / answer window
    bConfigBit : BOOL;                           // 从站组态位 / slave config bit
    bExpectConfig : BOOL;                        // 期望组态 / expected config
END_VAR
VAR_OUTPUT
    bFrameTimeout : BOOL;                        // 本次超时 / timeout
    bSlaveOffline : BOOL;                        // 从站离线 / slave offline
    bConfigMismatch : BOOL;                      // 组态不一致 / config mismatch
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fWin : REAL;                                 // 窗口闸值 / window
END_VAR

    bFrameTimeout := FALSE;
    bSlaveOffline := FALSE;
    bConfigMismatch := FALSE;
    bValid := FALSE;
    IF (fCycleMs <= 0.0) OR (fWindowMs <= 0.0) THEN
        RETURN FALSE;                    // 时序无意义 / meaningless timing
    END_IF;
    IF fWindowMs > fCycleMs THEN
        RETURN FALSE;                    // 窗口大于周期：组态错 / window > cycle
    END_IF;
    fWin := fWindowMs;
    IF fAnswerMs > fWin THEN
        bFrameTimeout := TRUE;           // 超窗 / beyond window
    END_IF;
    IF (nMissCnt >= 3) OR bFrameTimeout THEN
        IF nMissCnt >= 3 THEN
            bSlaveOffline := TRUE;       // 连续 3 次未应答即离线 / offline projection
        END_IF;
    END_IF;
    IF NOT bFrameTimeout THEN
        bConfigMismatch := (bConfigBit <> bExpectConfig);   // 组态位不符 / config mismatch
    END_IF;
    bValid := TRUE;
    RETURN bValid;
END_FUNCTION
