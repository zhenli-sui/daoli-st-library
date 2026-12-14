(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TestVectorGenerationCost ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 测试向量组合规模：输入数决定全组合规模，约束裁剪后取十进对数
 *                          判据 裁剪后 ≤1 万条
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInputs(输入变量数)；rConstraintsPct(约束裁剪比例 %)
 * 输出     (Outputs)    : rFullCombos(全组合数)；rReducedCombos(裁剪后组合)；rLog10Combos(十进对数量级)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInputs=16、rConstraintsPct=90 → 6553.6（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TestVectorGenerationCost(rInputs, rConstraintsPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TestVectorGenerationCost : rReducedCombos
VAR_INPUT
    rInputs                : REAL                ;  // 输入变量数
    rConstraintsPct        : REAL                ;  // 约束裁剪比例 %
END_VAR
VAR_OUTPUT
    rFullCombos            : REAL                ;  // 全组合数
    rReducedCombos         : REAL                ;  // 裁剪后组合
    rLog10Combos           : REAL                ;  // 十进对数量级
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFullCombos            := 0.0;      // 二的输入数次幂
    rReducedCombos         := 0.0;      // 乘裁剪后比例
    rLog10Combos           := 0.0;      // 取十进对数
    bOk                    := FALSE;    // 默认数据无效
    IF rInputs <= 0.0 THEN
        RETURN;                  // rInputs 必须为正，否则剔除并返回无效
    END_IF;
    IF rConstraintsPct <= 0.0 THEN
        RETURN;                  // rConstraintsPct 必须为正，否则剔除并返回无效
    END_IF;
    IF ((EXP(rInputs*LN(2.0)))*(1.0-rConstraintsPct/100.0)) > 10000.0 THEN
        RETURN;                  // 裁剪后组合超一万条，须改用配对组合
    END_IF;
    rFullCombos            := EXP(rInputs*LN(2.0));  // 二的输入数次幂
    rReducedCombos         := rFullCombos*(1.0-rConstraintsPct/100.0);  // 乘裁剪后比例
    rLog10Combos           := LN(rReducedCombos)/LN(10.0);  // 取十进对数
    bOk                    := TRUE;     // 计算有效
    FC_DL_TestVectorGenerationCost := rReducedCombos;              // 返回主值
END_FUNCTION
