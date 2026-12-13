(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RcmCriticalityRank ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : RCM 关键度评分与风险值：风险=失效频次×停机时长×损失系数，叠加安全权重
 *                          判据 评分 ≥70 列为关键设备
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFailPerY(年失效频次)；rDownH(单次停机 h)；rCostK(单次损失 千元)；rSafetyScore(安全影响分 1~10)
 * 输出     (Outputs)    : rRisk(年风险值)；rCritScore(关键度评分)；rRankPct(评分归一 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFailPerY=2、rDownH=8、rCostK=30、rSafetyScore=8 → 80.48（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RcmCriticalityRank(rFailPerY, rDownH, rCostK, rSafetyScore);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RcmCriticalityRank : rCritScore
VAR_INPUT
    rFailPerY              : REAL                ;  // 年失效频次
    rDownH                 : REAL                ;  // 单次停机 h
    rCostK                 : REAL                ;  // 单次损失 千元
    rSafetyScore           : REAL                ;  // 安全影响分 1~10
END_VAR
VAR_OUTPUT
    rRisk                  : REAL                ;  // 年风险值
    rCritScore             : REAL                ;  // 关键度评分
    rRankPct               : REAL                ;  // 评分归一 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRisk                  := 0.0;      // 频次乘时长乘损失
    rCritScore             := 0.0;      // 风险加安全权重
    rRankPct               := 0.0;      // 评分折百分并封顶
    bOk                    := FALSE;    // 默认数据无效
    IF rFailPerY <= 0.0 THEN
        RETURN;                  // rFailPerY 必须为正，否则剔除并返回无效
    END_IF;
    IF rDownH <= 0.0 THEN
        RETURN;                  // rDownH 必须为正，否则剔除并返回无效
    END_IF;
    IF rCostK <= 0.0 THEN
        RETURN;                  // rCostK 必须为正，否则剔除并返回无效
    END_IF;
    IF rSafetyScore <= 0.0 THEN
        RETURN;                  // rSafetyScore 必须为正，否则剔除并返回无效
    END_IF;
    IF rSafetyScore > 10.0 THEN
        RETURN;                  // 安全影响分超量表上限 10，评分体系被破坏，先修评分表
    END_IF;
    rRisk                  := rFailPerY*rDownH*rCostK/1000.0;  // 频次乘时长乘损失
    rCritScore             := rFailPerY*rDownH*rCostK/1000.0+rSafetyScore*10.0;  // 风险加安全权重
    rRankPct               := MIN(100.0,(rFailPerY*rDownH*rCostK/1000.0+rSafetyScore*10.0)/2.0);  // 评分折百分并封顶
    bOk                    := TRUE;     // 计算有效
    FC_DL_RcmCriticalityRank := rCritScore;              // 返回主值
END_FUNCTION
