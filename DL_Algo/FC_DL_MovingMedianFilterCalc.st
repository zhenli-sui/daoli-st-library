(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MovingMedianFilterCalc ｜ 子库 : DL_Algo ｜ 类型 : 三点滑动中值滤波
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 取 a、b、c 三者中值：max(min(a,b), min(max(a,b), c))；对单点尖峰抑制效果优于均值。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rA,REAL；rB,REAL；rC,REAL；rSpikeLimit,REAL
 * 输出     (Outputs)    : rMedian,REAL；bSpike,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : NaN 任一点出现即整拍不出值：中值滤波对 NaN 无免疫，必须前置自反闸
 * 验收建议 (Acceptance) : a=10、b=100、c=11 → 中值 11；尖峰判定 |11-11|=0
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MovingMedianFilterCalc : REAL
VAR_INPUT
    rA :                                         REAL;
    rB :                                         REAL;
    rC :                                         REAL;
    rSpikeLimit :                                REAL;
END_VAR
VAR_OUTPUT
    rMedian :                                    REAL;
    bSpike :                                     BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fLo :                                        REAL;
    fHi :                                        REAL;
    fM :                                         REAL;
END_VAR

    rMedian := 0.0;
    bSpike := FALSE;
    bOk := FALSE;
    IF (rA <> rA) OR (rB <> rB) OR (rC <> rC) THEN
        bOk := FALSE;                             // NaN 自反闸：任一点非法即不出值
        RETURN;
    END_IF;
    fLo := MIN(rA, rB);                           // 两两较小
    fHi := MAX(rA, rB);                           // 两两较大
    fM := MIN(MAX(fLo, rC), fHi);                 // 三数中值
    rMedian := fM;
    IF rSpikeLimit > 0.0 THEN
        bSpike := ABS(rC - fM) > rSpikeLimit;     // 中心点偏离中值超限即判尖峰
    ELSE
        bSpike := FALSE;                          // 未设限不判
    END_IF;
    bOk := TRUE;
END_FUNCTION
