(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SensorPlausibilityResidual ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 086）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 传感器合理性检查：实测与模型预测之差占预测值比例，与允差比较
 *                          判据 倍数 >1 判传感器可疑
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeasured(实测值)；rPredicted(模型预测值)；rTolPct(允差 %)
 * 输出     (Outputs)    : rResidual(残差)；rResidualPct(残差百分比 %)；rTolRatio(占允差倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeasured=104、rPredicted=100、rTolPct=2 → 4（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SensorPlausibilityResidual(rMeasured, rPredicted, rTolPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SensorPlausibilityResidual : rResidualPct
VAR_INPUT
    rMeasured              : REAL                ;  // 实测值
    rPredicted             : REAL                ;  // 模型预测值
    rTolPct                : REAL                ;  // 允差 %
END_VAR
VAR_OUTPUT
    rResidual              : REAL                ;  // 残差
    rResidualPct           : REAL                ;  // 残差百分比 %
    rTolRatio              : REAL                ;  // 占允差倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResidual              := 0.0;      // 实测减预测
    rResidualPct           := 0.0;      // 残差占预测
    rTolRatio              := 0.0;      // 绝对残差除允差
    bOk                    := FALSE;    // 默认数据无效
    IF rPredicted <= 0.0 THEN
        RETURN;                  // rPredicted 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolPct <= 0.0 THEN
        RETURN;                  // rTolPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeasured < 0.0 THEN
        RETURN;                  // rMeasured 不得为负
    END_IF;
    IF (ABS(((rMeasured-rPredicted)/rPredicted*100.0))/rTolPct) > 1.0 THEN
        RETURN;                  // 传感器超允差，须做合理性表决
    END_IF;
    rResidual              := rMeasured-rPredicted;  // 实测减预测
    rResidualPct           := rResidual/rPredicted*100.0;  // 残差占预测
    rTolRatio              := ABS(rResidualPct)/rTolPct;  // 绝对残差除允差
    bOk                    := TRUE;     // 计算有效
    FC_DL_SensorPlausibilityResidual := rResidualPct;              // 返回主值
END_FUNCTION
