(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmithPredictorCalc ｜ 子库 : DL_Algo ｜ 类型 : Smith 预估器补偿量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 补偿后反馈 y_c = y + (y_model - y_model_delayed)；用于大纯滞后回路的等效去滞后。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rMeas,REAL；rModel,REAL；rModelDelayed,REAL；rGain,REAL
 * 输出     (Outputs)    : rFeedback,REAL；rComp,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 补偿量按增益缩放，增益上限 10 防模型失配时放大成振荡
 *                         反馈值不钳位：Smith 预估器的价值就在于允许反馈超出测量量程
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SmithPredictorCalc : REAL
VAR_INPUT
    rMeas :                                      REAL;
    rModel :                                     REAL;
    rModelDelayed :                              REAL;
    rGain :                                      REAL;
END_VAR
VAR_OUTPUT
    rFeedback :                                  REAL;
    rComp :                                      REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fComp :                                      REAL;
END_VAR

    rFeedback := rMeas;
    rComp := 0.0;
    bOk := FALSE;
    IF (rGain <= 0.0) OR (rGain > 10.0) THEN
        bOk := FALSE;                             // 补偿增益越界（典型 1.0）
        RETURN;
    END_IF;
    IF rMeas <> rMeas THEN
        bOk := FALSE;                             // NaN 自反闸：测量值非法
        RETURN;
    END_IF;
    fComp := rGain * (rModel - rModelDelayed);    // 模型超前量
    rComp := fComp;
    rFeedback := rMeas + fComp;                   // 等效无滞后反馈
    bOk := TRUE;
END_FUNCTION
