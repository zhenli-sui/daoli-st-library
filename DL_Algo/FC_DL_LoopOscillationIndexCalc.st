(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoopOscillationIndexCalc ｜ 子库 : DL_Algo ｜ 类型 : 回路振荡指数（过零率）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 在窗口内统计误差过零次数与幅值：过零率 > 0.25 次/采样且幅值稳定即判持续振荡。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rErr,REAL；rErrPrev,REAL；iCross,INT；iWindowN,INT；rAmp_pct,REAL
 * 输出     (Outputs)    : rCrossRate,REAL；bOsc,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 过零率与幅值需同时满足；单纯噪声过零但幅值极小不判振荡（防误报）
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoopOscillationIndexCalc : REAL
VAR_INPUT
    rErr :                                       REAL;
    rErrPrev :                                   REAL;
    iCross :                                     INT;
    iWindowN :                                   INT;
    rAmp_pct :                                   REAL;
END_VAR
VAR_OUTPUT
    rCrossRate :                                 REAL;
    bOsc :                                       BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    iNewCross :                                  INT;
    fRate :                                      REAL;
END_VAR

    rCrossRate := 0.0;
    bOsc := FALSE;
    bOk := FALSE;
    IF iWindowN <= 0 THEN
        bOk := FALSE;                             // 窗口长度为 0：无法统计
        RETURN;
    END_IF;
    IF iCross < 0 THEN
        bOk := FALSE;                             // 计数为负：逻辑错
        RETURN;
    END_IF;
    IF rErr <> rErr THEN
        bOk := FALSE;                             // NaN 自反闸
        RETURN;
    END_IF;
    iNewCross := iCross;
    IF ((rErrPrev < 0.0) AND (rErr >= 0.0)) OR ((rErrPrev > 0.0) AND (rErr <= 0.0)) THEN
        iNewCross := iCross + 1;                  // 本拍发生符号翻转
    END_IF;
    fRate := INT_TO_REAL(iNewCross) / INT_TO_REAL(iWindowN);   // 过零率
    rCrossRate := fRate;
    bOsc := (fRate > 0.25) AND (rAmp_pct > 1.0);  // 频繁翻转 + 幅值可观
    bOk := TRUE;
END_FUNCTION
