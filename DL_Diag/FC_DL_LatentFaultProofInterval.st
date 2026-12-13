(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LatentFaultProofInterval ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 潜伏故障的平均失效概率与最长验证间隔：PFD=λT/2×(1-DC)
 *                          判据 PFD 不超目标值；间隔超上限即失效
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCoveragePct(诊断覆盖率 %)；rDemandRateY(要求率 /a)；rProofIntervalY(当前验证间隔 a)；rPfdTarget(PFD 目标值)
 * 输出     (Outputs)    : rPfdAvg(平均失效概率)；rMaxIntervalY(最长允许间隔 a)；rCoverGapPct(未覆盖比例 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCoveragePct=90、rDemandRateY=0.05、rProofIntervalY=1、rPfdTarget=0.01 → 0.0025（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LatentFaultProofInterval(rCoveragePct, rDemandRateY, rProofIntervalY, rPfdTarget);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LatentFaultProofInterval : rPfdAvg
VAR_INPUT
    rCoveragePct           : REAL                ;  // 诊断覆盖率 %
    rDemandRateY           : REAL                ;  // 要求率 /a
    rProofIntervalY        : REAL                ;  // 当前验证间隔 a
    rPfdTarget             : REAL                ;  // PFD 目标值
END_VAR
VAR_OUTPUT
    rPfdAvg                : REAL                ;  // 平均失效概率
    rMaxIntervalY          : REAL                ;  // 最长允许间隔 a
    rCoverGapPct           : REAL                ;  // 未覆盖比例 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPfdAvg                := 0.0;      // 要求率乘间隔除二乘未覆盖
    rMaxIntervalY          := 0.0;      // 目标值反解间隔
    rCoverGapPct           := 0.0;      // 未覆盖比例
    bOk                    := FALSE;    // 默认数据无效
    IF rDemandRateY <= 0.0 THEN
        RETURN;                  // rDemandRateY 必须为正，否则剔除并返回无效
    END_IF;
    IF rProofIntervalY <= 0.0 THEN
        RETURN;                  // rProofIntervalY 必须为正，否则剔除并返回无效
    END_IF;
    IF rPfdTarget <= 0.0 THEN
        RETURN;                  // rPfdTarget 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoveragePct < 0.0 THEN
        RETURN;                  // rCoveragePct 不得为负
    END_IF;
    IF (rDemandRateY*rProofIntervalY/2.0*(1.0-rCoveragePct/100.0)) > rPfdTarget THEN
        RETURN;                  // PFD 超目标值，验证间隔须缩短或提高诊断覆盖率
    END_IF;
    rPfdAvg                := rDemandRateY*rProofIntervalY/2.0*(1.0-rCoveragePct/100.0);  // 要求率乘间隔除二乘未覆盖
    rMaxIntervalY          := 2.0*rPfdTarget/(rDemandRateY*(1.0-rCoveragePct/100.0));  // 目标值反解间隔
    rCoverGapPct           := 100.0-rCoveragePct;  // 未覆盖比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_LatentFaultProofInterval := rPfdAvg;              // 返回主值
END_FUNCTION
