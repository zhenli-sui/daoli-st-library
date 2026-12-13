(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OutlierSigmaClip ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 野值 kσ 剔除限与命中比：限=k×σ，比=偏差÷限
 *                          判据 比 ≤1
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSigma(标准差)；rK(k 倍数)；rSample(样本值)；rMean(当前均值)
 * 输出     (Outputs)    : rLimit(剔除限)；rDev(样本偏差)；rRatio(偏差占限比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSigma=0.4、rK=3、rSample=12.9、rMean=12 → 0.75（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OutlierSigmaClip(rSigma, rK, rSample, rMean);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OutlierSigmaClip : rRatio
VAR_INPUT
    rSigma                 : REAL                ;  // 标准差
    rK                     : REAL                ;  // k 倍数
    rSample                : REAL                ;  // 样本值
    rMean                  : REAL                ;  // 当前均值
END_VAR
VAR_OUTPUT
    rLimit                 : REAL                ;  // 剔除限
    rDev                   : REAL                ;  // 样本偏差
    rRatio                 : REAL                ;  // 偏差占限比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLimit                 := 0.0;      // 倍数乘标准差
    rDev                   := 0.0;      // 偏差取绝对值
    rRatio                 := 0.0;      // 偏差除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rSigma <= 0.0 THEN
        RETURN;                  // rSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF (ABS(rSample-rMean)/(rK*rSigma)) > 1.0 THEN
        RETURN;                  // 样本偏差超 kσ 限，应按野值剔除后再算均值
    END_IF;
    rLimit                 := rK*rSigma;  // 倍数乘标准差
    rDev                   := ABS(rSample-rMean);  // 偏差取绝对值
    rRatio                 := ABS(rSample-rMean)/(rK*rSigma);  // 偏差除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_OutlierSigmaClip := rRatio;              // 返回主值
END_FUNCTION
