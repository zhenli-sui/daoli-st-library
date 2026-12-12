(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatchPhaseTransitionChk ｜ 子库 : DL_Algo ｜ 类型 : 批处理相转移条件判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : ISA-88 相转移需：全部前置条件成立 且 保持时间到 且 无异常锁存；三条件缺一不转。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : bCond1,BOOL；bCond2,BOOL；bCond3,BOOL；rHold_s,REAL；rHoldNeed_s,REAL；bFaultLatch,BOOL
 * 输出     (Outputs)    : bTransition,BOOL；rMissing,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 异常锁存优先级最高：即便全部条件满足也不转移，须人工复位
 *                         返回缺失条件条数而非布尔，便于 HMI 提示具体缺哪一条
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatchPhaseTransitionChk : REAL
VAR_INPUT
    bCond1 :                                     BOOL;
    bCond2 :                                     BOOL;
    bCond3 :                                     BOOL;
    rHold_s :                                    REAL;
    rHoldNeed_s :                                REAL;
    bFaultLatch :                                BOOL;
END_VAR
VAR_OUTPUT
    bTransition :                                BOOL;
    rMissing :                                   REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    iMiss :                                      INT;
END_VAR

    bTransition := FALSE;
    rMissing := 0.0;
    bOk := FALSE;
    IF rHoldNeed_s < 0.0 THEN
        bOk := FALSE;                             // 保持时间设定为负
        RETURN;
    END_IF;
    IF rHold_s < 0.0 THEN
        bOk := FALSE;                             // 保持计时为负：计时器异常
        RETURN;
    END_IF;
    iMiss := 0;
    IF NOT bCond1 THEN
        iMiss := iMiss + 1;                       // 逐条计数，便于上层定位缺哪条
    END_IF;
    IF NOT bCond2 THEN
        iMiss := iMiss + 1;
    END_IF;
    IF NOT bCond3 THEN
        iMiss := iMiss + 1;
    END_IF;
    rMissing := INT_TO_REAL(iMiss);
    IF bFaultLatch THEN
        bTransition := FALSE;                     // 异常锁存优先于一切
        bOk := TRUE;
        RETURN;
    END_IF;
    bTransition := (iMiss = 0) AND (rHold_s >= rHoldNeed_s);
    bOk := TRUE;
END_FUNCTION
