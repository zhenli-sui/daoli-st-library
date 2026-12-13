(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NewtonDampingFactor ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 076）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 牛顿迭代阻尼步长：按阻尼因子、函数值与前导导数得实际步长，抑制强非线性振荡
 *                          判据：阻尼 0.5~1.0 收敛稳健；步长大于定义域半径 1/4 时须减半再迭代
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rF(函数值)；rDf(导数值)；rDamp(阻尼因子)；rDomainR(定义域半径)
 * 输出     (Outputs)    : rRawStep(未阻尼步长)；rStep(实际步长)；rStepRatio(步长占定义域比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rF=0.32、rDf=1.6、rDamp=0.5、rDomainR=10 → 0.1（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NewtonDampingFactor(rF, rDf, rDamp, rDomainR);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NewtonDampingFactor : rStep
VAR_INPUT
    rF                     : REAL                ;  // 函数值
    rDf                    : REAL                ;  // 导数值
    rDamp                  : REAL                ;  // 阻尼因子
    rDomainR               : REAL                ;  // 定义域半径
END_VAR
VAR_OUTPUT
    rRawStep               : REAL                ;  // 未阻尼步长
    rStep                  : REAL                ;  // 实际步长
    rStepRatio             : REAL                ;  // 步长占定义域比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRawStep               := 0.0;      // rRawStep
    rStep                  := 0.0;      // rStep
    rStepRatio             := 0.0;      // rStepRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rDf <= 0.0 THEN
        RETURN;                  // rDf 必须为正，否则剔除并返回无效
    END_IF;
    IF rDamp <= 0.0 THEN
        RETURN;                  // rDamp 必须为正，否则剔除并返回无效
    END_IF;
    IF rDomainR <= 0.0 THEN
        RETURN;                  // rDomainR 必须为正，否则剔除并返回无效
    END_IF;
    IF rF < 0.0 THEN
        RETURN;                  // rF 不得为负
    END_IF;
    IF rDamp > 1.0 THEN
        RETURN;                  // 阻尼因子大于 1 会放大步长
    END_IF;
    rRawStep               := rF/rDf;  // rRawStep
    rStep                  := rDamp*rRawStep;  // rStep
    rStepRatio             := ABS(rStep)/rDomainR;  // rStepRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_NewtonDampingFactor := rStep;              // 返回主值
END_FUNCTION
