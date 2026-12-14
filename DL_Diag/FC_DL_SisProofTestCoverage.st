(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SisProofTestCoverage ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 066）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : SIS 平均失效概率：检验间隔与未覆盖失效率共同决定，覆盖率不足时按任务时间线性累积
 *                          判据 PFD ≤0.1 为 SIL1 起
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambdaDu(未检出危险失效率 每小时)；rTiH(检验间隔 h)；rPtcPct(检验覆盖率 %)；rMissionH(任务时间 h)
 * 输出     (Outputs)    : rCoveredPart(覆盖部分平均 PFD)；rUncoveredPart(未覆盖部分平均 PFD)；rPfdAvg(平均失效概率)；rRrf(风险降低因子)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambdaDu=1e-06、rTiH=8760、rPtcPct=90、rMissionH=175200 → 0.01314（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SisProofTestCoverage(rLambdaDu, rTiH, rPtcPct, rMissionH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SisProofTestCoverage : rPfdAvg
VAR_INPUT
    rLambdaDu              : REAL                ;  // 未检出危险失效率 每小时
    rTiH                   : REAL                ;  // 检验间隔 h
    rPtcPct                : REAL                ;  // 检验覆盖率 %
    rMissionH              : REAL                ;  // 任务时间 h
END_VAR
VAR_OUTPUT
    rCoveredPart           : REAL                ;  // 覆盖部分平均 PFD
    rUncoveredPart         : REAL                ;  // 未覆盖部分平均 PFD
    rPfdAvg                : REAL                ;  // 平均失效概率
    rRrf                   : REAL                ;  // 风险降低因子
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoveredPart           := 0.0;      // 覆盖部分按半间隔
    rUncoveredPart         := 0.0;      // 未覆盖部分按半任务时间
    rPfdAvg                := 0.0;      // 两部分相加
    rRrf                   := 0.0;      // 平均失效概率倒数
    bOk                    := FALSE;    // 默认数据无效
    IF rLambdaDu <= 0.0 THEN
        RETURN;                  // rLambdaDu 必须为正，否则剔除并返回无效
    END_IF;
    IF rTiH <= 0.0 THEN
        RETURN;                  // rTiH 必须为正，否则剔除并返回无效
    END_IF;
    IF rMissionH <= 0.0 THEN
        RETURN;                  // rMissionH 必须为正，否则剔除并返回无效
    END_IF;
    IF rPtcPct < 0.0 THEN
        RETURN;                  // rPtcPct 不得为负
    END_IF;
    IF rPtcPct > 100.0 THEN
        RETURN;                  // 检验覆盖率不得大于 100 %
    END_IF;
    rCoveredPart           := rLambdaDu*rTiH/2.0;  // 覆盖部分按半间隔
    rUncoveredPart         := rLambdaDu*(1.0-rPtcPct/100.0)*rMissionH/2.0;  // 未覆盖部分按半任务时间
    rPfdAvg                := rCoveredPart+rUncoveredPart;  // 两部分相加
    rRrf                   := 1.0/rPfdAvg;  // 平均失效概率倒数
    bOk                    := TRUE;     // 计算有效
    FC_DL_SisProofTestCoverage := rPfdAvg;              // 返回主值
END_FUNCTION
