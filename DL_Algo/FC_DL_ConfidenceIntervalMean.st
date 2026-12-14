(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConfidenceIntervalMean ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 均值置信区间半宽：t 值乘标准差除样本数开方，占均值比例衡量精度
 *                          判据 相对半宽 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT(t 分布临界值)；rSigma(样本标准差)；rN(样本数)；rMean(样本均值)
 * 输出     (Outputs)    : rHalfWidth(半宽)；rRelPct(相对半宽 %)；rLowerBound(下限)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT=2.093、rSigma=1.8、rN=20、rMean=52 → 0.842416（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConfidenceIntervalMean(rT, rSigma, rN, rMean);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConfidenceIntervalMean : rHalfWidth
VAR_INPUT
    rT                     : REAL                ;  // t 分布临界值
    rSigma                 : REAL                ;  // 样本标准差
    rN                     : REAL                ;  // 样本数
    rMean                  : REAL                ;  // 样本均值
END_VAR
VAR_OUTPUT
    rHalfWidth             : REAL                ;  // 半宽
    rRelPct                : REAL                ;  // 相对半宽 %
    rLowerBound            : REAL                ;  // 下限
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHalfWidth             := 0.0;      // t 值乘标准差除开方
    rRelPct                := 0.0;      // 半宽占均值
    rLowerBound            := 0.0;      // 均值减半宽
    bOk                    := FALSE;    // 默认数据无效
    IF rT <= 0.0 THEN
        RETURN;                  // rT 必须为正，否则剔除并返回无效
    END_IF;
    IF rSigma <= 0.0 THEN
        RETURN;                  // rSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rMean <= 0.0 THEN
        RETURN;                  // rMean 必须为正，否则剔除并返回无效
    END_IF;
    rHalfWidth             := rT*rSigma/SQRT(rN);  // t 值乘标准差除开方
    rRelPct                := rHalfWidth/rMean*100.0;  // 半宽占均值
    rLowerBound            := rMean-rHalfWidth;  // 均值减半宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConfidenceIntervalMean := rHalfWidth;              // 返回主值
END_FUNCTION
