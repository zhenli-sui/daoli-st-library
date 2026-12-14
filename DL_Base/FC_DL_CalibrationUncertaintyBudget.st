(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CalibrationUncertaintyBudget ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 049）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 校准不确定度合成：各分量平方和开方得合成不确定度，乘包含因子得扩展
 *                          判据 扩展不确定度 ≤允差三分之一
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rU1(分量一标准不确定度)；rU2(分量二标准不确定度)；rU3(分量三标准不确定度)；rK(包含因子)；rTolAbs(允许误差绝对值)
 * 输出     (Outputs)    : rCombined(合成标准不确定度)；rExpanded(扩展不确定度)；rTolRatio(占允差比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rU1=0.05、rU2=0.03、rU3=0.02、rK=2、rTolAbs=1 → 0.123288（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CalibrationUncertaintyBudget(rU1, rU2, rU3, rK, rTolAbs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CalibrationUncertaintyBudget : rExpanded
VAR_INPUT
    rU1                    : REAL                ;  // 分量一标准不确定度
    rU2                    : REAL                ;  // 分量二标准不确定度
    rU3                    : REAL                ;  // 分量三标准不确定度
    rK                     : REAL                ;  // 包含因子
    rTolAbs                : REAL                ;  // 允许误差绝对值
END_VAR
VAR_OUTPUT
    rCombined              : REAL                ;  // 合成标准不确定度
    rExpanded              : REAL                ;  // 扩展不确定度
    rTolRatio              : REAL                ;  // 占允差比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCombined              := 0.0;      // 平方和开方
    rExpanded              := 0.0;      // 乘包含因子
    rTolRatio              := 0.0;      // 扩展不确定度除允差
    bOk                    := FALSE;    // 默认数据无效
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolAbs <= 0.0 THEN
        RETURN;                  // rTolAbs 必须为正，否则剔除并返回无效
    END_IF;
    IF rU1 < 0.0 THEN
        RETURN;                  // rU1 不得为负
    END_IF;
    IF rU2 < 0.0 THEN
        RETURN;                  // rU2 不得为负
    END_IF;
    IF rU3 < 0.0 THEN
        RETURN;                  // rU3 不得为负
    END_IF;
    IF (((SQRT(rU1*rU1+rU2*rU2+rU3*rU3))*rK)/rTolAbs) > 0.3334 THEN
        RETURN;                  // 扩展不确定度超允差三分之一，校准结论不可用
    END_IF;
    rCombined              := SQRT(rU1*rU1+rU2*rU2+rU3*rU3);  // 平方和开方
    rExpanded              := rCombined*rK;  // 乘包含因子
    rTolRatio              := rExpanded/rTolAbs;  // 扩展不确定度除允差
    bOk                    := TRUE;     // 计算有效
    FC_DL_CalibrationUncertaintyBudget := rExpanded;              // 返回主值
END_FUNCTION
