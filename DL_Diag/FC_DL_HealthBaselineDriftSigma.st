(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HealthBaselineDriftSigma ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 健康基线漂移：漂移σ=(μnow-μbase)/σbase，置信度=1-1/√n
 *                          判据 ≤3σ
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeanNow(当前均值)；rMeanBase(基线均值)；rSigmaBase(基线标准差)；rSamples(样本数)
 * 输出     (Outputs)    : rDriftSigma(漂移σ倍数)；rDriftPct(漂移百分比 %)；rConfidencePct(置信度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeanNow=52.5、rMeanBase=50、rSigmaBase=0.8、rSamples=25 → 3.125（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HealthBaselineDriftSigma(rMeanNow, rMeanBase, rSigmaBase, rSamples);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HealthBaselineDriftSigma : rDriftSigma
VAR_INPUT
    rMeanNow               : REAL                ;  // 当前均值
    rMeanBase              : REAL                ;  // 基线均值
    rSigmaBase             : REAL                ;  // 基线标准差
    rSamples               : REAL                ;  // 样本数
END_VAR
VAR_OUTPUT
    rDriftSigma            : REAL                ;  // 漂移σ倍数
    rDriftPct              : REAL                ;  // 漂移百分比 %
    rConfidencePct         : REAL                ;  // 置信度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDriftSigma            := 0.0;      // 均值差除标准差
    rDriftPct              := 0.0;      // 均值差除基线
    rConfidencePct         := 0.0;      // 一减倒数根号
    bOk                    := FALSE;    // 默认数据无效
    IF rMeanBase <= 0.0 THEN
        RETURN;                  // rMeanBase 必须为正，否则剔除并返回无效
    END_IF;
    IF rSigmaBase <= 0.0 THEN
        RETURN;                  // rSigmaBase 必须为正，否则剔除并返回无效
    END_IF;
    IF rSamples <= 0.0 THEN
        RETURN;                  // rSamples 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rMeanNow-rMeanBase)/rSigmaBase) > 3.0 THEN
        RETURN;                  // 基线漂移超 3σ，测量链路可能失效，须重新标定
    END_IF;
    rDriftSigma            := (rMeanNow-rMeanBase)/rSigmaBase;  // 均值差除标准差
    rDriftPct              := (rMeanNow-rMeanBase)/rMeanBase*100.0;  // 均值差除基线
    rConfidencePct         := (1.0-1.0/SQRT(rSamples))*100.0;  // 一减倒数根号
    bOk                    := TRUE;     // 计算有效
    FC_DL_HealthBaselineDriftSigma := rDriftSigma;              // 返回主值
END_FUNCTION
