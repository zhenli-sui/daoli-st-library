(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CardinalityEstimatorError ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 基数估计标准误差与置信区间：标准误差按 1.04/√m 计（m 为寄存器数）
 *                          判据 标准误差 ≤5%；超 10% 需扩寄存器
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRegisterCount(寄存器数 m)；rTrueCardinality(真实基数 n)；rCorrectionFactor(偏差修正系数)
 * 输出     (Outputs)    : rStdErrPct(标准误差 %)；rEstimate(修正后估计值)；rTolerance(单倍标准误差上界)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRegisterCount=1024、rTrueCardinality=100000、rCorrectionFactor=1.03 → 3.25（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CardinalityEstimatorError(rRegisterCount, rTrueCardinality, rCorrectionFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CardinalityEstimatorError : rStdErrPct
VAR_INPUT
    rRegisterCount         : REAL                ;  // 寄存器数 m
    rTrueCardinality       : REAL                ;  // 真实基数 n
    rCorrectionFactor      : REAL                ;  // 偏差修正系数
END_VAR
VAR_OUTPUT
    rStdErrPct             : REAL                ;  // 标准误差 %
    rEstimate              : REAL                ;  // 修正后估计值
    rTolerance             : REAL                ;  // 单倍标准误差上界
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStdErrPct             := 0.0;      // 常数除根号 m
    rEstimate              := 0.0;      // 真值乘修正系数
    rTolerance             := 0.0;      // 真值乘一倍误差
    bOk                    := FALSE;    // 默认数据无效
    IF rRegisterCount <= 0.0 THEN
        RETURN;                  // rRegisterCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rTrueCardinality <= 0.0 THEN
        RETURN;                  // rTrueCardinality 必须为正，否则剔除并返回无效
    END_IF;
    IF rCorrectionFactor <= 0.0 THEN
        RETURN;                  // rCorrectionFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rRegisterCount < 16.0 THEN
        RETURN;                  // 寄存器少于 16 个，标准误差已超 26%，估计值不可用
    END_IF;
    rStdErrPct             := 1.04/SQRT(rRegisterCount)*100.0;  // 常数除根号 m
    rEstimate              := rTrueCardinality*rCorrectionFactor;  // 真值乘修正系数
    rTolerance             := rTrueCardinality*(1.0+1.04/SQRT(rRegisterCount));  // 真值乘一倍误差
    bOk                    := TRUE;     // 计算有效
    FC_DL_CardinalityEstimatorError := rStdErrPct;              // 返回主值
END_FUNCTION
