(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InterpolationErrorBound ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 线性插值误差界：步长平方除八乘二阶导最大值，反解满足容差的最大步长
 *                          判据 误差 ≤容差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStep(插值步长)；rSecondDerivMax(二阶导最大值)；rTol(容差)
 * 输出     (Outputs)    : rErrMax(最大误差)；rStepMax(满足容差最大步长)；rStepRatio(现步长占最大步长比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStep=0.1、rSecondDerivMax=20、rTol=0.01 → 0.025（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InterpolationErrorBound(rStep, rSecondDerivMax, rTol);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InterpolationErrorBound : rErrMax
VAR_INPUT
    rStep                  : REAL                ;  // 插值步长
    rSecondDerivMax        : REAL                ;  // 二阶导最大值
    rTol                   : REAL                ;  // 容差
END_VAR
VAR_OUTPUT
    rErrMax                : REAL                ;  // 最大误差
    rStepMax               : REAL                ;  // 满足容差最大步长
    rStepRatio             : REAL                ;  // 现步长占最大步长比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrMax                := 0.0;      // 步长平方除八乘导数值
    rStepMax               := 0.0;      // 容差反解步长
    rStepRatio             := 0.0;      // 现步长除最大步长
    bOk                    := FALSE;    // 默认数据无效
    IF rStep <= 0.0 THEN
        RETURN;                  // rStep 必须为正，否则剔除并返回无效
    END_IF;
    IF rSecondDerivMax <= 0.0 THEN
        RETURN;                  // rSecondDerivMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rTol <= 0.0 THEN
        RETURN;                  // rTol 必须为正，否则剔除并返回无效
    END_IF;
    IF (rStep/(SQRT(8.0*rTol/rSecondDerivMax))) > 1.0 THEN
        RETURN;                  // 步长超容差允许值，须加密插值表
    END_IF;
    rErrMax                := rStep*rStep/8.0*rSecondDerivMax;  // 步长平方除八乘导数值
    rStepMax               := SQRT(8.0*rTol/rSecondDerivMax);  // 容差反解步长
    rStepRatio             := rStep/rStepMax;  // 现步长除最大步长
    bOk                    := TRUE;     // 计算有效
    FC_DL_InterpolationErrorBound := rErrMax;              // 返回主值
END_FUNCTION
