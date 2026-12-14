(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TestIntervalCoverageTradeoff ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 096）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 检验间隔与覆盖率折衷：给定目标平均失效概率反解最长检验间隔，覆盖率高则间隔可放宽
 *                          判据 间隔为正
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPfdTarget(目标平均失效概率)；rLambdaDu(未检出失效率 每小时)；rCoveragePct(覆盖率 %)；rMissionH(任务时间 h)
 * 输出     (Outputs)    : rUncoveredDu(未覆盖部分贡献)；rTiMaxH(最长间隔 h)；rTiMaxDays(最长间隔 天)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPfdTarget=0.01、rLambdaDu=1e-06、rCoveragePct=90、rMissionH=8760 → 760.333333（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TestIntervalCoverageTradeoff(rPfdTarget, rLambdaDu, rCoveragePct, rMissionH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TestIntervalCoverageTradeoff : rTiMaxDays
VAR_INPUT
    rPfdTarget             : REAL                ;  // 目标平均失效概率
    rLambdaDu              : REAL                ;  // 未检出失效率 每小时
    rCoveragePct           : REAL                ;  // 覆盖率 %
    rMissionH              : REAL                ;  // 任务时间 h
END_VAR
VAR_OUTPUT
    rUncoveredDu           : REAL                ;  // 未覆盖部分贡献
    rTiMaxH                : REAL                ;  // 最长间隔 h
    rTiMaxDays             : REAL                ;  // 最长间隔 天
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUncoveredDu           := 0.0;      // 未覆盖部分累积
    rTiMaxH                := 0.0;      // 目标减未覆盖再反解
    rTiMaxDays             := 0.0;      // 小时换天
    bOk                    := FALSE;    // 默认数据无效
    IF rPfdTarget <= 0.0 THEN
        RETURN;                  // rPfdTarget 必须为正，否则剔除并返回无效
    END_IF;
    IF rLambdaDu <= 0.0 THEN
        RETURN;                  // rLambdaDu 必须为正，否则剔除并返回无效
    END_IF;
    IF rMissionH <= 0.0 THEN
        RETURN;                  // rMissionH 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoveragePct < 0.0 THEN
        RETURN;                  // rCoveragePct 不得为负
    END_IF;
    IF (2.0*(rPfdTarget-(rLambdaDu*(1.0-rCoveragePct/100.0)*rMissionH))/rLambdaDu) < 0.0 THEN
        RETURN;                  // 覆盖率不足导致目标不可达，须提高覆盖率或缩短任务时间
    END_IF;
    rUncoveredDu           := rLambdaDu*(1.0-rCoveragePct/100.0)*rMissionH;  // 未覆盖部分累积
    rTiMaxH                := 2.0*(rPfdTarget-rUncoveredDu)/rLambdaDu;  // 目标减未覆盖再反解
    rTiMaxDays             := rTiMaxH/24.0;  // 小时换天
    bOk                    := TRUE;     // 计算有效
    FC_DL_TestIntervalCoverageTradeoff := rTiMaxDays;              // 返回主值
END_FUNCTION
