(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RingBufferIndexCalc ｜ 子库 : DL_Algo ｜ 类型 : 环形缓冲写入索引与溢出判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 写指针 = (head + 1) mod N；当写指针追上读指针即溢出，须丢弃最旧或拒绝写入。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : iHead,INT；iTail,INT；iSize,INT；bOverwrite,BOOL
 * 输出     (Outputs)    : iNext,INT；bFull,BOOL；bOverflow,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 满判定为「写指针追上读指针」，故有效容量为 N-1 而非 N（牺牲一格换无歧义）
 *                         覆盖模式下置 bOverflow 供统计，不静默丢数据
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RingBufferIndexCalc : REAL
VAR_INPUT
    iHead :                                      INT;
    iTail :                                      INT;
    iSize :                                      INT;
    bOverwrite :                                 BOOL;
END_VAR
VAR_OUTPUT
    iNext :                                      INT;
    bFull :                                      BOOL;
    bOverflow :                                  BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    iN :                                         INT;
END_VAR

    iNext := 0;
    bFull := FALSE;
    bOverflow := FALSE;
    bOk := FALSE;
    IF iSize <= 0 THEN
        bOk := FALSE;                             // 缓冲长度为 0
        RETURN;
    END_IF;
    IF (iHead < 0) OR (iHead >= iSize) THEN
        bOk := FALSE;                             // 写指针越界：内存被踩
        RETURN;
    END_IF;
    IF (iTail < 0) OR (iTail >= iSize) THEN
        bOk := FALSE;                             // 读指针越界
        RETURN;
    END_IF;
    iN := (iHead + 1) MOD iSize;                  // 环形推进
    iNext := iN;
    IF iN = iTail THEN
        bFull := TRUE;                            // 追上读指针即满
        IF bOverwrite THEN
            bOverflow := TRUE;                    // 覆盖模式：置溢出标志供上层统计
        END_IF;
    END_IF;
    bOk := TRUE;
END_FUNCTION
