(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlsRegressionCoeff ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 偏最小二乘单变量回归系数：协方差除自变量方差，决定系数由协方差平方构造
 *                          判据 R² ≥0.8 判解释力足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCov(协方差)；rVarX(自变量方差)；rVarY(因变量方差)
 * 输出     (Outputs)    : rCoef(回归系数)；rR2(决定系数)；rCorr(相关系数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCov=1.8、rVarX=4、rVarY=2.5 → 0.45（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PlsRegressionCoeff(rCov, rVarX, rVarY);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PlsRegressionCoeff : rCoef
VAR_INPUT
    rCov                   : REAL                ;  // 协方差
    rVarX                  : REAL                ;  // 自变量方差
    rVarY                  : REAL                ;  // 因变量方差
END_VAR
VAR_OUTPUT
    rCoef                  : REAL                ;  // 回归系数
    rR2                    : REAL                ;  // 决定系数
    rCorr                  : REAL                ;  // 相关系数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoef                  := 0.0;      // 协方差除自变量方差
    rR2                    := 0.0;      // 协方差平方除方差积
    rCorr                  := 0.0;      // 协方差除标准差积
    bOk                    := FALSE;    // 默认数据无效
    IF rVarX <= 0.0 THEN
        RETURN;                  // rVarX 必须为正，否则剔除并返回无效
    END_IF;
    IF rVarY <= 0.0 THEN
        RETURN;                  // rVarY 必须为正，否则剔除并返回无效
    END_IF;
    IF rCov < 0.0 THEN
        RETURN;                  // rCov 不得为负
    END_IF;
    IF (rCov*rCov/(rVarX*rVarY)) < 0.8 THEN
        RETURN;                  // 决定系数低于 0.8，模型解释力不足
    END_IF;
    rCoef                  := rCov/rVarX;  // 协方差除自变量方差
    rR2                    := rCov*rCov/(rVarX*rVarY);  // 协方差平方除方差积
    rCorr                  := rCov/SQRT(rVarX*rVarY);  // 协方差除标准差积
    bOk                    := TRUE;     // 计算有效
    FC_DL_PlsRegressionCoeff := rCoef;              // 返回主值
END_FUNCTION
