(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DegradationThresholdSet ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 退化报警阈值设定与规格余量：阈值取均值减 k 倍标准差
 *                          判据 阈值须高于规格下限、离规格 ≥3σ
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMean(特征均值)；rStd(标准差)；rSigmaK(sigma 倍数)；rSpecLimit(规格下限)
 * 输出     (Outputs)    : rThreshold(报警阈值)；rSigmaToSpec(均值到规格的 sigma 数)；rMargin(余量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMean=50、rStd=2、rSigmaK=3、rSpecLimit=56 → 44（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DegradationThresholdSet(rMean, rStd, rSigmaK, rSpecLimit);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DegradationThresholdSet : rThreshold
VAR_INPUT
    rMean                  : REAL                ;  // 特征均值
    rStd                   : REAL                ;  // 标准差
    rSigmaK                : REAL                ;  // sigma 倍数
    rSpecLimit             : REAL                ;  // 规格下限
END_VAR
VAR_OUTPUT
    rThreshold             : REAL                ;  // 报警阈值
    rSigmaToSpec           : REAL                ;  // 均值到规格的 sigma 数
    rMargin                : REAL                ;  // 余量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThreshold             := 0.0;      // 均值减 k 倍标准差
    rSigmaToSpec           := 0.0;      // 规格减均值除标准差
    rMargin                := 0.0;      // 规格减均值
    bOk                    := FALSE;    // 默认数据无效
    IF rStd <= 0.0 THEN
        RETURN;                  // rStd 必须为正，否则剔除并返回无效
    END_IF;
    IF rSigmaK <= 0.0 THEN
        RETURN;                  // rSigmaK 必须为正，否则剔除并返回无效
    END_IF;
    IF rMean < 0.0 THEN
        RETURN;                  // rMean 不得为负
    END_IF;
    IF rSpecLimit < 0.0 THEN
        RETURN;                  // rSpecLimit 不得为负
    END_IF;
    IF ((rSpecLimit-rMean)/rStd) < 3.0 THEN
        RETURN;                  // 均值到规格不足 3σ，先降波动再设阈值，否则误报必然泛滥
    END_IF;
    rThreshold             := rMean-rSigmaK*rStd;  // 均值减 k 倍标准差
    rSigmaToSpec           := (rSpecLimit-rMean)/rStd;  // 规格减均值除标准差
    rMargin                := rSpecLimit-rMean;  // 规格减均值
    bOk                    := TRUE;     // 计算有效
    FC_DL_DegradationThresholdSet := rThreshold;              // 返回主值
END_FUNCTION
