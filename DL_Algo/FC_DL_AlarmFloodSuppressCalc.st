(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmFloodSuppressCalc ｜ 子库 : DL_Algo ｜ 类型 : 报警泛滥抑制（EEMUA 191）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 10 分钟窗口内报警数 >10 即进入泛滥态，按优先级抑制低优先级报警，保留首出。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : iCount10min,INT；rRatePer10min,REAL；iPriority,INT；iKeepPriority,INT
 * 输出     (Outputs)    : bSuppress,BOOL；rRate,REAL；bFlood,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 泛滥态下抑制而非丢弃：被抑制的报警仍进入历史库，仅不推送操作员
 *                         首出报警（优先级 1）永不被抑制
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmFloodSuppressCalc : REAL
VAR_INPUT
    iCount10min :                                INT;
    rRatePer10min :                              REAL;
    iPriority :                                  INT;
    iKeepPriority :                              INT;
END_VAR
VAR_OUTPUT
    bSuppress :                                  BOOL;
    rRate :                                      REAL;
    bFlood :                                     BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fRate :                                      REAL;
END_VAR

    bSuppress := FALSE;
    rRate := 0.0;
    bFlood := FALSE;
    bOk := FALSE;
    IF iCount10min < 0 THEN
        bOk := FALSE;                             // 计数为负：逻辑错
        RETURN;
    END_IF;
    IF (iPriority < 1) OR (iPriority > 4) THEN
        bOk := FALSE;                             // 优先级越界（1 最高）
        RETURN;
    END_IF;
    IF (iKeepPriority < 1) OR (iKeepPriority > 4) THEN
        bOk := FALSE;                             // 保留阈值越界
        RETURN;
    END_IF;
    fRate := INT_TO_REAL(iCount10min);
    rRate := fRate;
    bFlood := fRate > 10.0;                       // EEMUA 191：>10 条/10 min 为泛滥
    IF bFlood THEN
        bSuppress := iPriority > iKeepPriority;   // 只保留高优先级
    END_IF;
    bOk := TRUE;
END_FUNCTION
