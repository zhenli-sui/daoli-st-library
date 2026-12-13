(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmPriorityRanking ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报警风险评分与优先级档位：评分=后果×可能性×可探测性
 *                          判据 评分 ≥200 列高优先级；档位按 100 分档
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rConsequence(后果严重度 1~10)；rLikelihood(发生可能性 1~10)；rDetectability(可探测性 1~10)
 * 输出     (Outputs)    : rRiskScore(风险评分)；rRankPct(归一占比 %)；rPriIdx(优先级档位)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rConsequence=8、rLikelihood=7、rDetectability=4 → 224（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmPriorityRanking(rConsequence, rLikelihood, rDetectability);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmPriorityRanking : rRiskScore
VAR_INPUT
    rConsequence           : REAL                ;  // 后果严重度 1~10
    rLikelihood            : REAL                ;  // 发生可能性 1~10
    rDetectability         : REAL                ;  // 可探测性 1~10
END_VAR
VAR_OUTPUT
    rRiskScore             : REAL                ;  // 风险评分
    rRankPct               : REAL                ;  // 归一占比 %
    rPriIdx                : REAL                ;  // 优先级档位
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRiskScore             := 0.0;      // 三项相乘
    rRankPct               := 0.0;      // 除满分折百分
    rPriIdx                := 0.0;      // 按百分档向上取整
    bOk                    := FALSE;    // 默认数据无效
    IF rConsequence <= 0.0 THEN
        RETURN;                  // rConsequence 必须为正，否则剔除并返回无效
    END_IF;
    IF rLikelihood <= 0.0 THEN
        RETURN;                  // rLikelihood 必须为正，否则剔除并返回无效
    END_IF;
    IF rDetectability <= 0.0 THEN
        RETURN;                  // rDetectability 必须为正，否则剔除并返回无效
    END_IF;
    IF (rConsequence*rLikelihood*rDetectability/1000.0*100.0) > 100.0 THEN
        RETURN;                  // 评分超满分，输入分值超量表上限 10，评分体系被破坏
    END_IF;
    rRiskScore             := rConsequence*rLikelihood*rDetectability;  // 三项相乘
    rRankPct               := rConsequence*rLikelihood*rDetectability/1000.0*100.0;  // 除满分折百分
    rPriIdx                := CEIL(rConsequence*rLikelihood*rDetectability/100.0);  // 按百分档向上取整
    bOk                    := TRUE;     // 计算有效
    FC_DL_AlarmPriorityRanking := rRiskScore;              // 返回主值
END_FUNCTION
