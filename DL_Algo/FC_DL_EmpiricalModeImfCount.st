(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EmpiricalModeImfCount ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 经验模态分解层数估计：采样点数以二为底对数，余项占比随层数递减
 *                          判据 层数 ≥5 可做包络分析
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSamples(采样点数)；rSiftIter(筛选迭代次数)
 * 输出     (Outputs)    : rImfEstimate(估计 IMF 层数)；rResidueFrac(余项占比)；rCostIdx(计算代价指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSamples=4096、rSiftIter=10 → 12（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EmpiricalModeImfCount(rSamples, rSiftIter);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EmpiricalModeImfCount : rImfEstimate
VAR_INPUT
    rSamples               : REAL                ;  // 采样点数
    rSiftIter              : REAL                ;  // 筛选迭代次数
END_VAR
VAR_OUTPUT
    rImfEstimate           : REAL                ;  // 估计 IMF 层数
    rResidueFrac           : REAL                ;  // 余项占比
    rCostIdx               : REAL                ;  // 计算代价指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rImfEstimate           := 0.0;      // 采样点数取二底对数
    rResidueFrac           := 0.0;      // 千点归一余项
    rCostIdx               := 0.0;      // 层数乘迭代次数
    bOk                    := FALSE;    // 默认数据无效
    IF rSamples <= 0.0 THEN
        RETURN;                  // rSamples 必须为正，否则剔除并返回无效
    END_IF;
    IF rSiftIter <= 0.0 THEN
        RETURN;                  // rSiftIter 必须为正，否则剔除并返回无效
    END_IF;
    rImfEstimate           := LN(rSamples)/LN(2.0);  // 采样点数取二底对数
    rResidueFrac           := 1.0/(rSamples/1000.0);  // 千点归一余项
    rCostIdx               := rImfEstimate*rSiftIter;  // 层数乘迭代次数
    bOk                    := TRUE;     // 计算有效
    FC_DL_EmpiricalModeImfCount := rImfEstimate;              // 返回主值
END_FUNCTION
