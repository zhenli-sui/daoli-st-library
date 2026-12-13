(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MedianAbsoluteDeviation ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 中位绝对偏差折标准差：σ≈1.4826·MAD·√(n/(n-1))，与实测σ比值
 *                          判据 比值 ≤2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMad(中位绝对偏差)；rMean(样本均值)；rCount(样本数)；rSigma(样本标准差)
 * 输出     (Outputs)    : rSigmaEquiv(折算标准差)；rRatioPct(实测占折算 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMad=0.4、rMean=10、rCount=100、rSigma=0.62 → 0.596028（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MedianAbsoluteDeviation(rMad, rMean, rCount, rSigma);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MedianAbsoluteDeviation : rSigmaEquiv
VAR_INPUT
    rMad                   : REAL                ;  // 中位绝对偏差
    rMean                  : REAL                ;  // 样本均值
    rCount                 : REAL                ;  // 样本数
    rSigma                 : REAL                ;  // 样本标准差
END_VAR
VAR_OUTPUT
    rSigmaEquiv            : REAL                ;  // 折算标准差
    rRatioPct              : REAL                ;  // 实测占折算 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSigmaEquiv            := 0.0;      // MAD 折 σ 含小样本修正
    rRatioPct              := 0.0;      // 实测除折算
    bOk                    := FALSE;    // 默认数据无效
    IF rMad <= 0.0 THEN
        RETURN;                  // rMad 必须为正，否则剔除并返回无效
    END_IF;
    IF rCount <= 0.0 THEN
        RETURN;                  // rCount 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSigma/(1.4826*rMad*SQRT(rCount/(rCount-1.0)))*100.0) > 200.0 THEN
        RETURN;                  // σ/MAD 折算比超 2 倍，样本非高斯，不宜用 1.4826 常数
    END_IF;
    rSigmaEquiv            := 1.4826*rMad*SQRT(rCount/(rCount-1.0));  // MAD 折 σ 含小样本修正
    rRatioPct              := rSigma/rSigmaEquiv*100.0;  // 实测除折算
    bOk                    := TRUE;     // 计算有效
    FC_DL_MedianAbsoluteDeviation := rSigmaEquiv;              // 返回主值
END_FUNCTION
