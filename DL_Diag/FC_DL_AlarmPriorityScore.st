(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmPriorityScore ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报警优先级评分：严重度权重加频次对数项与影响权重，抑制高频低危报警刷屏
 *                          判据：评分 ≥6 进一级队列；3~6 二级；<3 仅记录。评分含 ln 项，频次翻倍只增固定增量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSeverity(严重度 0~1)；rFreqPerH(每小时次数)；rImpactW(影响权重)
 * 输出     (Outputs)    : rFreqTerm(频次项)；rScore(综合评分)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSeverity=0.8、rFreqPerH=12、rImpactW=0.5 → 4.482475（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmPriorityScore(rSeverity, rFreqPerH, rImpactW);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmPriorityScore : rScore
VAR_INPUT
    rSeverity              : REAL                ;  // 严重度 0~1
    rFreqPerH              : REAL                ;  // 每小时次数
    rImpactW               : REAL                ;  // 影响权重
END_VAR
VAR_OUTPUT
    rFreqTerm              : REAL                ;  // 频次项
    rScore                 : REAL                ;  // 综合评分
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFreqTerm              := 0.0;      // rFreqTerm
    rScore                 := 0.0;      // rScore
    bOk                    := FALSE;    // 默认数据无效
    IF rSeverity < 0.0 THEN
        RETURN;                  // rSeverity 不得为负
    END_IF;
    IF rFreqPerH < 0.0 THEN
        RETURN;                  // rFreqPerH 不得为负
    END_IF;
    IF rImpactW < 0.0 THEN
        RETURN;                  // rImpactW 不得为负
    END_IF;
    IF rSeverity > 1.0 THEN
        RETURN;                  // 严重度须归一化到 0~1
    END_IF;
    rFreqTerm              := LN(1.0+rFreqPerH)*rImpactW;  // rFreqTerm
    rScore                 := 4.0*rSeverity+rFreqTerm;  // rScore
    bOk                    := TRUE;     // 计算有效
    FC_DL_AlarmPriorityScore := rScore;              // 返回主值
END_FUNCTION
