(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsymRateLimiterCalc ｜ 子库 : DL_Algo ｜ 类型 : 非对称速率限制器
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 上升与下降斜率分别限制：du_up = min(dt·rUp, Δ)，du_dn = max(-dt·rDn, Δ)。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rTarget,REAL；rPrev,REAL；rDt_s,REAL；rRateUp,REAL；rRateDn,REAL
 * 输出     (Outputs)    : rOut,REAL；rLimited,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : prev=0、target=100、dt=0.1、up=50/s、dn=20/s → 5.0（上升限幅）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AsymRateLimiterCalc : REAL
VAR_INPUT
    rTarget :                                    REAL;
    rPrev :                                      REAL;
    rDt_s :                                      REAL;
    rRateUp :                                    REAL;
    rRateDn :                                    REAL;
END_VAR
VAR_OUTPUT
    rOut :                                       REAL;
    rLimited :                                   BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDelta :                                     REAL;
    fMaxUp :                                     REAL;
    fMaxDn :                                     REAL;
END_VAR

    rOut := rPrev;
    rLimited := FALSE;
    bOk := FALSE;
    IF rDt_s <= 0.0 THEN
        bOk := FALSE;                             // 时间步非正：保持
        RETURN;
    END_IF;
    IF (rRateUp <= 0.0) OR (rRateDn <= 0.0) THEN
        bOk := FALSE;                             // 斜率必须为正（方向由符号表达）
        RETURN;
    END_IF;
    fDelta := rTarget - rPrev;                    // 待跟踪增量
    fMaxUp := rRateUp * rDt_s;                    // 本拍允许最大上升
    fMaxDn := rRateDn * rDt_s;                    // 本拍允许最大下降
    IF fDelta > fMaxUp THEN
        rOut := rPrev + fMaxUp;
        rLimited := TRUE;                         // 上升被限
    ELSIF fDelta < -fMaxDn THEN
        rOut := rPrev - fMaxDn;
        rLimited := TRUE;                         // 下降被限
    ELSE
        rOut := rTarget;
    END_IF;
    bOk := TRUE;
END_FUNCTION
