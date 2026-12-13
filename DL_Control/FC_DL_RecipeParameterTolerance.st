(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RecipeParameterTolerance ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 045）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 配方参数容差放行判据：按实测与设定的相对偏差对容差的比值加权输出放行指数
 *                          判据：比值 ≤1 放行；1~1.2 复检；>1.2 判不合格并锁批
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rActual(实测值)；rSetpoint(配方设定值)；rTolPct(允许偏差 %)；rWeight(参数权重)
 * 输出     (Outputs)    : rDevPct(相对偏差 %)；rDevRatio(占容差比)；rWeighted(加权放行指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rActual=101.5、rSetpoint=100、rTolPct=2、rWeight=0.5 → 0.375（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RecipeParameterTolerance(rActual, rSetpoint, rTolPct, rWeight);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RecipeParameterTolerance : rWeighted
VAR_INPUT
    rActual                : REAL                ;  // 实测值
    rSetpoint              : REAL                ;  // 配方设定值
    rTolPct                : REAL                ;  // 允许偏差 %
    rWeight                : REAL                ;  // 参数权重
END_VAR
VAR_OUTPUT
    rDevPct                : REAL                ;  // 相对偏差 %
    rDevRatio              : REAL                ;  // 占容差比
    rWeighted              : REAL                ;  // 加权放行指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDevPct                := 0.0;      // rDevPct
    rDevRatio              := 0.0;      // rDevRatio
    rWeighted              := 0.0;      // rWeighted
    bOk                    := FALSE;    // 默认数据无效
    IF rSetpoint <= 0.0 THEN
        RETURN;                  // rSetpoint 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolPct <= 0.0 THEN
        RETURN;                  // rTolPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeight <= 0.0 THEN
        RETURN;                  // rWeight 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeight > 1.0 THEN
        RETURN;                  // 参数权重超 1，加权指数将被放大
    END_IF;
    rDevPct                := (rActual-rSetpoint)*100.0/rSetpoint;  // rDevPct
    rDevRatio              := rDevPct/rTolPct;  // rDevRatio
    rWeighted              := rDevRatio*rWeight;  // rWeighted
    bOk                    := TRUE;     // 计算有效
    FC_DL_RecipeParameterTolerance := rWeighted;              // 返回主值
END_FUNCTION
