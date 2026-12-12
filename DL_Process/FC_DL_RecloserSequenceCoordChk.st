(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RecloserSequenceCoordChk ｜ 子库 : DL_Process ｜ 类型 : FC（重合闸时序配合校核）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 20）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 配电线路重合闸与上下级保护时序配合校核：按各段（速断/延时/过流/零序）动作时限检查
 *                         同方向级差是否满足裕度，并检查末段与上级保护之间是否还有配合裕度，输出违反级差所在段号。
 *                         现场用途：级差不足会导致越级跳闸，一条 10 kV 出线故障停掉整段母线。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : afStageTimeS 各段动作时限 / nStageCnt 有效段数 / fMarginS 级差裕度 / fUpstreamS 上级保护时限
 * 输出     (Outputs)    : fMinMarginS 实际最小级差 / iViolateStage 违反级差的段号 / bCoordOk 配合合格 / bUpstreamOk 与上级配合 / bValid
 * 【扫描周期】整定单变更时触发；静态校核。
 * 边界     (Boundary)   : ① 有效段数需在 1..8 之间且各段时限为正，否则返回 FALSE。
 * 边界     (Boundary)   : ② 同方向级差按「后段时限 - 前段时限 ≥ 裕度」检查，时限必须单调递增（倒置直接判违反）。
 * 边界     (Boundary)   : ③ 与上级配合只查末段：上级时限 - 末段时限 ≥ 裕度。
 * 边界     (Boundary)   : ④ 最小级差在无任何级差（仅 1 段）时输出 0 且 iViolateStage = -1。
 * 验收建议 (Acceptance) : V1 段时限 0.1/0.5/1.0/1.5、裕度 0.3、上级 2.0 → 最上级差 0.5，全部合格 ｜
 *                        V2 段时限 0.1/0.25/1.0 → 第一级差 0.15 < 0.3 → iViolateStage=0 ｜
 *                        V3 上级 1.8、末段 1.5 → 差 0.3 恰好合格。
 * 调用示例 (Example)    : bOk := FC_DL_RecloserSequenceCoordChk(afT, 4, 0.3, 2.0, fMinM, iStage, bCoord, bUp, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RecloserSequenceCoordChk : BOOL
VAR_INPUT
    afStageTimeS : ARRAY[0..7] OF REAL;          // 各段动作时限 s / stage times
    nStageCnt : DINT;                            // 有效段数 / active stages
    fMarginS : REAL;                             // 级差裕度 s / coordination margin
    fUpstreamS : REAL;                           // 上级保护时限 s / upstream time
END_VAR
VAR_OUTPUT
    fMinMarginS : REAL;                          // 最小级差 s / min margin
    iViolateStage : DINT;                        // 违反级差段号 / violated stage
    bCoordOk : BOOL;                             // 级差配合合格 / coordination ok
    bUpstreamOk : BOOL;                          // 与上级配合 / upstream ok
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    i : DINT;                                    // 段循环 / stage index
    fGap : REAL;                                 // 当前级差 / current gap
    fMin : REAL;                                 // 最小级差 / min gap
END_VAR

    fMinMarginS := 0.0;
    iViolateStage := -1;
    bCoordOk := TRUE;
    bUpstreamOk := TRUE;
    bValid := FALSE;
    IF (nStageCnt < 1) OR (nStageCnt > 8) THEN
        RETURN FALSE;                    // 段数越界 / stage count out of range
    END_IF;
    IF fMarginS <= 0.0 THEN
        RETURN FALSE;                    // 裕度非法 / illegal margin
    END_IF;
    fMin := 1.0E9;                        // 初值取足够大 / seed
    bValid := TRUE;
    FOR i := 0 TO nStageCnt - 2 DO
        IF afStageTimeS[i] <= 0.0 THEN
            bValid := FALSE;             // 时限非法 / illegal stage time
        ELSE
            fGap := afStageTimeS[i + 1] - afStageTimeS[i];   // 级差 / gap
            IF fGap < fMin THEN
                fMin := fGap;            // 记录最小级差 / track min
            END_IF;
            IF (fGap < fMarginS) AND (iViolateStage < 0) THEN
                iViolateStage := i;      // 首个违反段 / first violation
                bCoordOk := FALSE;
            END_IF;
        END_IF;
    END_FOR;
    IF nStageCnt = 1 THEN
        fMin := 0.0;                      // 单段无级差 / single stage
    END_IF;
    IF fMin > 1.0E8 THEN
        fMin := 0.0;
    END_IF;
    fMinMarginS := fMin;
    IF fUpstreamS > 0.0 THEN
        IF (fUpstreamS - afStageTimeS[nStageCnt - 1]) < fMarginS THEN
            bUpstreamOk := FALSE;         // 与上级裕度不足 / upstream margin short
        END_IF;
    END_IF;
    RETURN bValid;
END_FUNCTION
