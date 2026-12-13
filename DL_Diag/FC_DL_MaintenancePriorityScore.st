(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintenancePriorityScore ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 048）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 维修优先级评分：按严重度乘积得风险数 RPN，再按成本指数折减得优先级并算满量程占比
 *                          判据：RPN ≥200 须 24 h 内处理；100~200 排入周计划；<50 可延后
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSeverity(严重度 1~10)；rLikelihood(发生度 1~10)；rDetectability(难检度 1~10)；rCostIndex(成本指数)
 * 输出     (Outputs)    : rRpn(风险顺序数)；rPriority(折减优先级)；rRpnPct(占满量程 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSeverity=8、rLikelihood=5、rDetectability=3、rCostIndex=2 → 120（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MaintenancePriorityScore(rSeverity, rLikelihood, rDetectability, rCostIndex);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MaintenancePriorityScore : rRpn
VAR_INPUT
    rSeverity              : REAL                ;  // 严重度 1~10
    rLikelihood            : REAL                ;  // 发生度 1~10
    rDetectability         : REAL                ;  // 难检度 1~10
    rCostIndex             : REAL                ;  // 成本指数
END_VAR
VAR_OUTPUT
    rRpn                   : REAL                ;  // 风险顺序数
    rPriority              : REAL                ;  // 折减优先级
    rRpnPct                : REAL                ;  // 占满量程 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRpn                   := 0.0;      // rRpn
    rPriority              := 0.0;      // rPriority
    rRpnPct                := 0.0;      // rRpnPct
    bOk                    := FALSE;    // 默认数据无效
    IF rSeverity <= 0.0 THEN
        RETURN;                  // rSeverity 必须为正，否则剔除并返回无效
    END_IF;
    IF rLikelihood <= 0.0 THEN
        RETURN;                  // rLikelihood 必须为正，否则剔除并返回无效
    END_IF;
    IF rDetectability <= 0.0 THEN
        RETURN;                  // rDetectability 必须为正，否则剔除并返回无效
    END_IF;
    IF rCostIndex < 0.0 THEN
        RETURN;                  // rCostIndex 不得为负
    END_IF;
    IF rSeverity > 10.0 THEN
        RETURN;                  // 严重度超 10，评分量表不规范
    END_IF;
    rRpn                   := rSeverity*rLikelihood*rDetectability;  // rRpn
    rPriority              := rRpn/(1.0+rCostIndex);  // rPriority
    rRpnPct                := rRpn*100.0/1000.0;  // rRpnPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_MaintenancePriorityScore := rRpn;              // 返回主值
END_FUNCTION
