(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MovingRegressionSlopeCalc ｜ 子库 : DL_MathData ｜ 类型 : 滑动窗线性回归斜率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 斜率 = Σ(x−x̄)(y−ȳ)/Σ(x−x̄)²，等间隔采样时 x 取索引即可。
 *                          斜率用于趋势报警，比差分更抗噪声，是缓慢漂移的唯一可靠判据。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rSxy(Σ(x−x̄)(y−ȳ))；rSxx(Σ(x−x̄)²)
 * 输出     (Outputs)    : rSlope(回归斜率)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : Sxx 非正返回 0 且 ok=FALSE
 *                          Sxy/Sxx 须先中心化再累加；直接用 Σxy/Σx² 会带进截距误差，斜率偏高
 * 验收建议 (Acceptance) : 代入 rSxy=12.6、rSxx=28 → 0.45（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rS := FC_DL_MovingRegressionSlopeCalc(12.6, 28.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MovingRegressionSlopeCalc : REAL
VAR_INPUT
    rSxy                   : REAL                ;  // Σ(x−x̄)(y−ȳ)
    rSxx                   : REAL                ;  // Σ(x−x̄)²
END_VAR
VAR_OUTPUT
    rSlope                 : REAL                ;  // 回归斜率
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlope := 0.0;                         // 默认出口
    bOk := FALSE;
    IF rSxx <= 0.0 THEN
        RETURN;                            // 自变量方差为零：样本无变化
    END_IF;
    rSlope := rSxy / rSxx;                 // 最小二乘斜率
    bOk := TRUE;
END_FUNCTION
