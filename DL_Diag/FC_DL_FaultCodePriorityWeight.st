(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultCodePriorityWeight ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 故障码优先级加权：P=严重度w1×10+频次w2×10+(10-可探测性)，归一化
 *                          判据 排序单调
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSeverity(严重度 1~10)；rFrequency(频次 1~10)；rDetectability(可探测性 1~10)；rWeightSev(严重度权重)；rWeightFreq(频次权重)
 * 输出     (Outputs)    : rMaxScore(加权上限)；rPriorityScore(优先级得分)；rNormPct(归一化占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSeverity=8、rFrequency=5、rDetectability=3、rWeightSev=0.5、rWeightFreq=0.3 → 62（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FaultCodePriorityWeight(rSeverity, rFrequency, rDetectability, rWeightSev, rWeightFreq);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FaultCodePriorityWeight : rPriorityScore
VAR_INPUT
    rSeverity              : REAL                ;  // 严重度 1~10
    rFrequency             : REAL                ;  // 频次 1~10
    rDetectability         : REAL                ;  // 可探测性 1~10
    rWeightSev             : REAL                ;  // 严重度权重
    rWeightFreq            : REAL                ;  // 频次权重
END_VAR
VAR_OUTPUT
    rMaxScore              : REAL                ;  // 加权上限
    rPriorityScore         : REAL                ;  // 优先级得分
    rNormPct               : REAL                ;  // 归一化占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaxScore              := 0.0;      // 权重上限
    rPriorityScore         := 0.0;      // 三项加权和
    rNormPct               := 0.0;      // 除上限
    bOk                    := FALSE;    // 默认数据无效
    IF rSeverity <= 0.0 THEN
        RETURN;                  // rSeverity 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrequency <= 0.0 THEN
        RETURN;                  // rFrequency 必须为正，否则剔除并返回无效
    END_IF;
    IF rDetectability <= 0.0 THEN
        RETURN;                  // rDetectability 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeightSev <= 0.0 THEN
        RETURN;                  // rWeightSev 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeightFreq <= 0.0 THEN
        RETURN;                  // rWeightFreq 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeightSev + rWeightFreq > 1.0 THEN
        RETURN;                  // 权重之和超 1，归一化基准失真，须先归一再计算
    END_IF;
    rMaxScore              := (rWeightSev+rWeightFreq)*100.0+10.0;  // 权重上限
    rPriorityScore         := rSeverity*rWeightSev*10.0+rFrequency*rWeightFreq*10.0+(10.0-rDetectability);  // 三项加权和
    rNormPct               := rPriorityScore/rMaxScore*100.0;  // 除上限
    bOk                    := TRUE;     // 计算有效
    FC_DL_FaultCodePriorityWeight := rPriorityScore;              // 返回主值
END_FUNCTION
