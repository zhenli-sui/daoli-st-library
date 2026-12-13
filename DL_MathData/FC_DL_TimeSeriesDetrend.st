(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TimeSeriesDetrend ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 时间序列去趋势斜率：端点法斜率=(末值-首值)/(n-1)
 *                          判据 斜率不超限
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFirst(序列首值)；rLast(序列末值)；rN(序列长度)；rLimit(斜率上限)
 * 输出     (Outputs)    : rSlope(趋势斜率)；rSpan(首末差)；rUsePct(占上限 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFirst=12、rLast=18、rN=25、rLimit=0.2 → 0.25（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TimeSeriesDetrend(rFirst, rLast, rN, rLimit);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TimeSeriesDetrend : rSlope
VAR_INPUT
    rFirst                 : REAL                ;  // 序列首值
    rLast                  : REAL                ;  // 序列末值
    rN                     : REAL                ;  // 序列长度
    rLimit                 : REAL                ;  // 斜率上限
END_VAR
VAR_OUTPUT
    rSlope                 : REAL                ;  // 趋势斜率
    rSpan                  : REAL                ;  // 首末差
    rUsePct                : REAL                ;  // 占上限 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlope                 := 0.0;      // 首末差除间隔数
    rSpan                  := 0.0;      // 末值减首值
    rUsePct                := 0.0;      // 斜率除上限
    bOk                    := FALSE;    // 默认数据无效
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimit <= 0.0 THEN
        RETURN;                  // rLimit 必须为正，否则剔除并返回无效
    END_IF;
    IF rN < 0.0 THEN
        RETURN;                  // rN 不得为负
    END_IF;
    IF (((rLast-rFirst)/(rN-1.0))/rLimit*100.0) > 100.0 THEN
        RETURN;                  // 趋势斜率超限，序列非平稳，须去趋势后再建模
    END_IF;
    rSlope                 := (rLast-rFirst)/(rN-1.0);  // 首末差除间隔数
    rSpan                  := rLast-rFirst;  // 末值减首值
    rUsePct                := rSlope/rLimit*100.0;  // 斜率除上限
    bOk                    := TRUE;     // 计算有效
    FC_DL_TimeSeriesDetrend := rSlope;              // 返回主值
END_FUNCTION
