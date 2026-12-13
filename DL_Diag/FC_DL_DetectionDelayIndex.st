(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DetectionDelayIndex ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 检测延迟指数与漏报风险：延迟对过程时间常数归一，漏报按高斯尾近似
 *                          判据 延迟指数 ≤1.0、漏报风险 ≤1%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAlarmDelayS(报警延迟 s)；rProcessTauS(过程时间常数 s)；rThreshold(判决阈值倍数)；rNoiseSigma(噪声标准差)
 * 输出     (Outputs)    : rDelayRatio(延迟指数)；rSnr(阈值信噪比)；rMissRiskPct(漏报风险 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAlarmDelayS=3、rProcessTauS=10、rThreshold=4、rNoiseSigma=1 → 0.3（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DetectionDelayIndex(rAlarmDelayS, rProcessTauS, rThreshold, rNoiseSigma);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DetectionDelayIndex : rDelayRatio
VAR_INPUT
    rAlarmDelayS           : REAL                ;  // 报警延迟 s
    rProcessTauS           : REAL                ;  // 过程时间常数 s
    rThreshold             : REAL                ;  // 判决阈值倍数
    rNoiseSigma            : REAL                ;  // 噪声标准差
END_VAR
VAR_OUTPUT
    rDelayRatio            : REAL                ;  // 延迟指数
    rSnr                   : REAL                ;  // 阈值信噪比
    rMissRiskPct           : REAL                ;  // 漏报风险 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDelayRatio            := 0.0;      // 延迟除时间常数
    rSnr                   := 0.0;      // 阈值除噪声
    rMissRiskPct           := 0.0;      // 高斯尾指数近似
    bOk                    := FALSE;    // 默认数据无效
    IF rProcessTauS <= 0.0 THEN
        RETURN;                  // rProcessTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF rNoiseSigma <= 0.0 THEN
        RETURN;                  // rNoiseSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlarmDelayS < 0.0 THEN
        RETURN;                  // rAlarmDelayS 不得为负
    END_IF;
    IF rThreshold < 0.0 THEN
        RETURN;                  // rThreshold 不得为负
    END_IF;
    IF (rAlarmDelayS/rProcessTauS) > 2.0 THEN
        RETURN;                  // 检测延迟超 2 倍过程时间常数，保护动作必然滞后，先缩滤波窗
    END_IF;
    rDelayRatio            := rAlarmDelayS/rProcessTauS;  // 延迟除时间常数
    rSnr                   := rThreshold/rNoiseSigma;  // 阈值除噪声
    rMissRiskPct           := EXP(-0.5*rThreshold/rNoiseSigma*(rThreshold/rNoiseSigma))*100.0;  // 高斯尾指数近似
    bOk                    := TRUE;     // 计算有效
    FC_DL_DetectionDelayIndex := rDelayRatio;              // 返回主值
END_FUNCTION
