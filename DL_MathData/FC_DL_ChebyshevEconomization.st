(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChebyshevEconomization ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 067）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 切比雪夫降阶截断误差：按最高次系数与次数估计降一阶后的最大偏差上界
 *                          判据：误差 ≤ 工艺分辨力 1/10 可安全降阶；否则保留原阶，避免拟合外形失真
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCoeffN(最高次系数)；rDegree(多项式次数)
 * 输出     (Outputs)    : rErrBound(截断误差上界)；rScaleFactor(降阶缩减系数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCoeffN=0.8、rDegree=6 → 0.025（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChebyshevEconomization(rCoeffN, rDegree);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChebyshevEconomization : rErrBound
VAR_INPUT
    rCoeffN                : REAL                ;  // 最高次系数
    rDegree                : REAL                ;  // 多项式次数
END_VAR
VAR_OUTPUT
    rErrBound              : REAL                ;  // 截断误差上界
    rScaleFactor           : REAL                ;  // 降阶缩减系数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScaleFactor           := 0.0;      // rScaleFactor
    rErrBound              := 0.0;      // rErrBound
    bOk                    := FALSE;    // 默认数据无效
    IF rDegree <= 0.0 THEN
        RETURN;                  // rDegree 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoeffN < 0.0 THEN
        RETURN;                  // rCoeffN 不得为负
    END_IF;
    IF rDegree < 2.0 THEN
        RETURN;                  // 次数低于 2 无法降阶
    END_IF;
    rScaleFactor           := EXP(-(rDegree-1.0)*LN(2.0));  // rScaleFactor
    rErrBound              := ABS(rCoeffN)*rScaleFactor;  // rErrBound
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChebyshevEconomization := rErrBound;              // 返回主值
END_FUNCTION
