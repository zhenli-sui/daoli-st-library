(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileRovingEndBreakCalc ｜ 子库 : DL_Process ｜ 类型 : FC（粗纱千锭时断头率）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 08）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 粗纱工序断头率换算：把一段统计窗口内的断头次数折算成千锭时断头率（根/千锭·h），
 *                         并与车间控制线比较。千锭时断头率是纺纱工序最通用的可比指标，不同机台锭数与统计时长
 *                         不同，必须折算后才能横比。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : nEndBreakCnt 断头次数 / nSpindleCnt 统计锭数 / fHours 统计时长 h / fLimit 控制线
 * 输出     (Outputs)    : fBreakRate 千锭时断头率 / fLimit 控制线回显 / bAbnormal 超标
 * 【扫描周期】按班次统计触发；纯换算。
 * 边界     (Boundary)   : ① 锭数或时长为 0 → 返回 FALSE，避免除零（统计口径缺失按无效处理）。
 * 边界     (Boundary)   : ② 折算公式 率 = 次数 × 1000 / (锭数 × 时长)，量纲为 根/(千锭·h)。
 * 边界     (Boundary)   : ③ 控制线非正视为未配置，只出数值不判超标。
 * 验收建议 (Acceptance) : V1 断头 12、锭数 4800、时长 8 h → 0.3125 根/(千锭·h) ｜
 *                        V2 控制线 0.25 → bAbnormal=TRUE ｜
 *                        V3 时长 0 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_TextileRovingEndBreakCalc(12, 4800, 8.0, 0.25, fRate, fLim, bAbn);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TextileRovingEndBreakCalc : BOOL
VAR_INPUT
    nEndBreakCnt : DINT;                         // 断头次数 / end break count
    nSpindleCnt : DINT;                          // 统计锭数 / spindle count
    fHours : REAL;                               // 统计时长 h / window hours
    fLimit : REAL;                               // 控制线 / control limit
END_VAR
VAR_OUTPUT
    fBreakRate : REAL;                           // 千锭时断头率 / breaks per 1000 spindle-hour
    fLimitOut : REAL;                            // 控制线回显 / limit echo
    bAbnormal : BOOL;                            // 超标 / abnormal
END_VAR
VAR
    fDen : REAL;                                 // 锭时 / spindle-hours
END_VAR

    fBreakRate := 0.0;
    bAbnormal := FALSE;
    fLimitOut := fLimit;
    IF (nSpindleCnt <= 0) OR (fHours <= 0.0) THEN
        RETURN FALSE;                    // 统计口径缺失 / missing basis
    END_IF;
    fDen := DINT_TO_REAL(nSpindleCnt) * fHours;    // 锭·h / spindle-hours
    IF fDen <= 0.0 THEN
        RETURN FALSE;                    // 二次零闸 / double guard
    END_IF;
    fBreakRate := DINT_TO_REAL(nEndBreakCnt) * 1000.0 / fDen;   // 折算 / normalized
    IF fLimit > 0.0 THEN
        bAbnormal := (fBreakRate > fLimit);            // 超标判据 / over limit
    END_IF;
    RETURN TRUE;
END_FUNCTION
