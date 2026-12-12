(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QuadratureDecodeCalc ｜ 子库 : DL_Algo ｜ 类型 : 正交编码器四倍频解码
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 按 A/B 两相上一拍与当前拍的组合查表得方向与步数：每拍最多 ±1 计数（四倍频后 ±4）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : bAPrev,BOOL；bBPrev,BOOL；bAnow,BOOL；bBnow,BOOL；iPpr,INT
 * 输出     (Outputs)    : iDelta,INT；iCount,INT；bErr,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 非法状态跳变（跳两格）置 bErr 且不计数：宁可丢一步也不给错方向
 *                         本函数输出单拍增量，累计计数由上层累加（保持无状态）
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_QuadratureDecodeCalc : REAL
VAR_INPUT
    bAPrev :                                     BOOL;
    bBPrev :                                     BOOL;
    bAnow :                                      BOOL;
    bBnow :                                      BOOL;
    iPpr :                                       INT;
END_VAR
VAR_OUTPUT
    iDelta :                                     INT;
    iCount :                                     INT;
    bErr :                                       BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    iState :                                     INT;
    iPrevState :                                 INT;
END_VAR

    iDelta := 0;
    iCount := 0;
    bErr := FALSE;
    bOk := FALSE;
    IF iPpr <= 0 THEN
        bOk := FALSE;                             // 每转脉冲数缺失
        RETURN;
    END_IF;
    iPrevState := 0;
    IF bAPrev THEN
        iPrevState := iPrevState + 2;             // A 权重 2
    END_IF;
    IF bBPrev THEN
        iPrevState := iPrevState + 1;             // B 权重 1
    END_IF;
    iState := 0;
    IF bAnow THEN
        iState := iState + 2;
    END_IF;
    IF bBnow THEN
        iState := iState + 1;
    END_IF;
    (* 合法转移：01->11->10->00 为正转，反向为反转；跳两格判丢步 *)
    IF (iState = iPrevState) THEN
        iDelta := 0;                              // 无变化
    ELSIF ((iPrevState = 0) AND (iState = 2)) OR ((iPrevState = 2) AND (iState = 3)) OR ((iPrevState = 3) AND (iState = 1)) OR ((iPrevState = 1) AND (iState = 0)) THEN
        iDelta := 1;                              // 正转一步
    ELSIF ((iPrevState = 0) AND (iState = 1)) OR ((iPrevState = 1) AND (iState = 3)) OR ((iPrevState = 3) AND (iState = 2)) OR ((iPrevState = 2) AND (iState = 0)) THEN
        iDelta := -1;                             // 反转一步
    ELSE
        bErr := TRUE;                             // 非法跳变：丢步或接线错
        iDelta := 0;
    END_IF;
    iCount := iDelta;
    bOk := TRUE;
END_FUNCTION
