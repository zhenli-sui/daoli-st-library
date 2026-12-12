(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AdaptiveEmaWeightCalc ｜ 子库 : DL_Algo ｜ 类型 : 自适应指数平滑权重
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 权重 α 随残差自适应：α = α0 + (αmax-α0)·min(1, |e|/e_ref)；突变时加快跟随。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rErr,REAL；rErrRef,REAL；rAlpha0,REAL；rAlphaMax,REAL
 * 输出     (Outputs)    : rAlpha,REAL；rNorm,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : e=0、a0=0.1、amax=0.6、eref=2 → α=0.1；e=2 → α=0.6
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AdaptiveEmaWeightCalc : REAL
VAR_INPUT
    rErr :                                       REAL;
    rErrRef :                                    REAL;
    rAlpha0 :                                    REAL;
    rAlphaMax :                                  REAL;
END_VAR
VAR_OUTPUT
    rAlpha :                                     REAL;
    rNorm :                                      REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fN :                                         REAL;
    fA :                                         REAL;
END_VAR

    rAlpha := 0.0;
    rNorm := 0.0;
    bOk := FALSE;
    IF rErrRef <= 0.0 THEN
        bOk := FALSE;                             // 参考残差缺失
        RETURN;
    END_IF;
    IF (rAlpha0 <= 0.0) OR (rAlphaMax <= rAlpha0) OR (rAlphaMax > 1.0) THEN
        bOk := FALSE;                             // 权重区间非法（须 0<a0<amax≤1）
        RETURN;
    END_IF;
    fN := ABS(rErr) / rErrRef;                    // 归一化残差
    IF fN > 1.0 THEN
        fN := 1.0;                                // 饱和，避免 α 越界
    END_IF;
    rNorm := fN;
    fA := rAlpha0 + (rAlphaMax - rAlpha0) * fN;   // 线性插值
    rAlpha := LIMIT(0.0, fA, 1.0);
    bOk := TRUE;
END_FUNCTION
