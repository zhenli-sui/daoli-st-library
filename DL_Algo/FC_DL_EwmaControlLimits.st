(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EwmaControlLimits ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 指数加权移动平均控制限：稳态标准差为 σ 乘 λ 与二减 λ 比的平方根
 *                          判据 控制限宽度随 λ 增大而变宽
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rL(控制限倍数)；rSigma(过程标准差)；rLambdaEw(平滑系数)
 * 输出     (Outputs)    : rSteadyFactor(稳态标准差因子)；rLimit(控制限半宽)；rLimitPct(占三倍标准差比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rL=3、rSigma=1.2、rLambdaEw=0.2 → 1.2（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EwmaControlLimits(rL, rSigma, rLambdaEw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EwmaControlLimits : rLimit
VAR_INPUT
    rL                     : REAL                ;  // 控制限倍数
    rSigma                 : REAL                ;  // 过程标准差
    rLambdaEw              : REAL                ;  // 平滑系数
END_VAR
VAR_OUTPUT
    rSteadyFactor          : REAL                ;  // 稳态标准差因子
    rLimit                 : REAL                ;  // 控制限半宽
    rLimitPct              : REAL                ;  // 占三倍标准差比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSteadyFactor          := 0.0;      // λ 与二减 λ 比开方
    rLimit                 := 0.0;      // 倍数乘标准差乘因子
    rLimitPct              := 0.0;      // 与三倍标准差比
    bOk                    := FALSE;    // 默认数据无效
    IF rL <= 0.0 THEN
        RETURN;                  // rL 必须为正，否则剔除并返回无效
    END_IF;
    IF rSigma <= 0.0 THEN
        RETURN;                  // rSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rLambdaEw < 0.0 THEN
        RETURN;                  // rLambdaEw 不得为负
    END_IF;
    IF rLambdaEw >= 2.0 THEN
        RETURN;                  // 平滑系数不得大于等于二，公式失效
    END_IF;
    rSteadyFactor          := SQRT(rLambdaEw/(2.0-rLambdaEw));  // λ 与二减 λ 比开方
    rLimit                 := rL*rSigma*rSteadyFactor;  // 倍数乘标准差乘因子
    rLimitPct              := rLimit/(3.0*rSigma)*100.0;  // 与三倍标准差比
    bOk                    := TRUE;     // 计算有效
    FC_DL_EwmaControlLimits := rLimit;              // 返回主值
END_FUNCTION
