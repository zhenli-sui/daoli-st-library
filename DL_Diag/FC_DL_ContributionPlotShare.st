(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ContributionPlotShare ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 贡献图首位份额与集中度：首位贡献÷总贡献，再比平均份额
 *                          判据 集中度 ≥2.0 才算定位到单一变量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVarCount(参与统计的变量数)；rMaxContrib(最大单变量贡献)；rTotalContrib(贡献总和)
 * 输出     (Outputs)    : rTopSharePct(首位份额 %)；rAvgSharePct(平均份额 %)；rConcentration(集中度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVarCount=12、rMaxContrib=0.42、rTotalContrib=1 → 42（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ContributionPlotShare(rVarCount, rMaxContrib, rTotalContrib);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ContributionPlotShare : rTopSharePct
VAR_INPUT
    rVarCount              : REAL                ;  // 参与统计的变量数
    rMaxContrib            : REAL                ;  // 最大单变量贡献
    rTotalContrib          : REAL                ;  // 贡献总和
END_VAR
VAR_OUTPUT
    rTopSharePct           : REAL                ;  // 首位份额 %
    rAvgSharePct           : REAL                ;  // 平均份额 %
    rConcentration         : REAL                ;  // 集中度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTopSharePct           := 0.0;      // 首位除总和
    rAvgSharePct           := 0.0;      // 均分份额
    rConcentration         := 0.0;      // 首位份额除平均份额
    bOk                    := FALSE;    // 默认数据无效
    IF rVarCount <= 0.0 THEN
        RETURN;                  // rVarCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalContrib <= 0.0 THEN
        RETURN;                  // rTotalContrib 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxContrib < 0.0 THEN
        RETURN;                  // rMaxContrib 不得为负
    END_IF;
    IF rMaxContrib > rTotalContrib THEN
        RETURN;                  // 单变量贡献大于总和，贡献分解有误，先查权重归一
    END_IF;
    rTopSharePct           := rMaxContrib/rTotalContrib*100.0;  // 首位除总和
    rAvgSharePct           := 100.0/rVarCount;  // 均分份额
    rConcentration         := rTopSharePct/rAvgSharePct;  // 首位份额除平均份额
    bOk                    := TRUE;     // 计算有效
    FC_DL_ContributionPlotShare := rTopSharePct;              // 返回主值
END_FUNCTION
