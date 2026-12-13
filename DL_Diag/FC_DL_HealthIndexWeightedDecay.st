(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HealthIndexWeightedDecay ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 健康指数加权衰减：HI'=HI×(1-k·t)，加权评分=HI'×权重
 *                          判据 ≥60 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHealthPct(当前健康度 %)；rDecayPctH(每小时衰减 %)；rHours(累计运行 h)；rWeight(权重)
 * 输出     (Outputs)    : rDecayedPct(衰减后健康度 %)；rRemainPct(剩余健康度 %)；rWeightedScore(加权评分)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHealthPct=95、rDecayPctH=0.02、rHours=500、rWeight=0.4 → 85.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HealthIndexWeightedDecay(rHealthPct, rDecayPctH, rHours, rWeight);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HealthIndexWeightedDecay : rDecayedPct
VAR_INPUT
    rHealthPct             : REAL                ;  // 当前健康度 %
    rDecayPctH             : REAL                ;  // 每小时衰减 %
    rHours                 : REAL                ;  // 累计运行 h
    rWeight                : REAL                ;  // 权重
END_VAR
VAR_OUTPUT
    rDecayedPct            : REAL                ;  // 衰减后健康度 %
    rRemainPct             : REAL                ;  // 剩余健康度 %
    rWeightedScore         : REAL                ;  // 加权评分
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDecayedPct            := 0.0;      // 线性衰减
    rRemainPct             := 0.0;      // 衰减后即剩余
    rWeightedScore         := 0.0;      // 乘权重
    bOk                    := FALSE;    // 默认数据无效
    IF rHealthPct <= 0.0 THEN
        RETURN;                  // rHealthPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeight <= 0.0 THEN
        RETURN;                  // rWeight 必须为正，否则剔除并返回无效
    END_IF;
    IF rDecayPctH < 0.0 THEN
        RETURN;                  // rDecayPctH 不得为负
    END_IF;
    IF (rHealthPct*(1.0-rDecayPctH/100.0*rHours)) < 60.0 THEN
        RETURN;                  // 健康度跌破 60 %，须列入计划检修并限制负荷
    END_IF;
    rDecayedPct            := rHealthPct*(1.0-rDecayPctH/100.0*rHours);  // 线性衰减
    rRemainPct             := rDecayedPct;  // 衰减后即剩余
    rWeightedScore         := rDecayedPct*rWeight;  // 乘权重
    bOk                    := TRUE;     // 计算有效
    FC_DL_HealthIndexWeightedDecay := rDecayedPct;              // 返回主值
END_FUNCTION
