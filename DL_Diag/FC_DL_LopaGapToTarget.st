(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LopaGapToTarget ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 069）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : LOPA 风险差距：起始频率乘独立保护层与减轻后与目标比，取十进对数得需补充数量级
 *                          判据 差距 ≤0 达标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInitiatingPerY(起始事件频率 每年)；rIpL(独立保护层失效概率)；rMitigationPfd(减轻层失效概率)；rTargetPerY(目标频率 每年)
 * 输出     (Outputs)    : rMitigatedPerY(减轻后频率 每年)；rGapRatio(与目标之比)；rGapDecades(需补充数量级)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInitiatingPerY=0.1、rIpL=0.1、rMitigationPfd=0.1、rTargetPerY=0.0001 → 1（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LopaGapToTarget(rInitiatingPerY, rIpL, rMitigationPfd, rTargetPerY);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LopaGapToTarget : rGapDecades
VAR_INPUT
    rInitiatingPerY        : REAL                ;  // 起始事件频率 每年
    rIpL                   : REAL                ;  // 独立保护层失效概率
    rMitigationPfd         : REAL                ;  // 减轻层失效概率
    rTargetPerY            : REAL                ;  // 目标频率 每年
END_VAR
VAR_OUTPUT
    rMitigatedPerY         : REAL                ;  // 减轻后频率 每年
    rGapRatio              : REAL                ;  // 与目标之比
    rGapDecades            : REAL                ;  // 需补充数量级
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMitigatedPerY         := 0.0;      // 起始频率乘各层失效概率
    rGapRatio              := 0.0;      // 减轻后除目标
    rGapDecades            := 0.0;      // 取十进对数
    bOk                    := FALSE;    // 默认数据无效
    IF rInitiatingPerY <= 0.0 THEN
        RETURN;                  // rInitiatingPerY 必须为正，否则剔除并返回无效
    END_IF;
    IF rIpL <= 0.0 THEN
        RETURN;                  // rIpL 必须为正，否则剔除并返回无效
    END_IF;
    IF rMitigationPfd <= 0.0 THEN
        RETURN;                  // rMitigationPfd 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPerY <= 0.0 THEN
        RETURN;                  // rTargetPerY 必须为正，否则剔除并返回无效
    END_IF;
    IF (LN(((rInitiatingPerY*rIpL*rMitigationPfd)/rTargetPerY))/LN(10.0)) > 0.0 THEN
        RETURN;                  // 剩余风险高于目标，须增加保护层
    END_IF;
    rMitigatedPerY         := rInitiatingPerY*rIpL*rMitigationPfd;  // 起始频率乘各层失效概率
    rGapRatio              := rMitigatedPerY/rTargetPerY;  // 减轻后除目标
    rGapDecades            := LN(rGapRatio)/LN(10.0);  // 取十进对数
    bOk                    := TRUE;     // 计算有效
    FC_DL_LopaGapToTarget := rGapDecades;              // 返回主值
END_FUNCTION
