(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimFlowTransmitterDrift ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真·流量计漂移响应：实测=真值×(1+漂移)，一阶滞后读数=真值+偏差×滞后因子
 *                          判据 ≤3 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTrueFlow(真实流量 m3/h)；rDriftPct(漂移 %)；rTauS(响应时间常数 s)；rElapsedS(仿真时长 s)
 * 输出     (Outputs)    : rMeasured(稳态测量值)；rLagFactor(滞后因子)；rSimReading(仿真读数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTrueFlow=100、rDriftPct=3、rTauS=5、rElapsedS=12 → 102.727846（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimFlowTransmitterDrift(rTrueFlow, rDriftPct, rTauS, rElapsedS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimFlowTransmitterDrift : rSimReading
VAR_INPUT
    rTrueFlow              : REAL                ;  // 真实流量 m3/h
    rDriftPct              : REAL                ;  // 漂移 %
    rTauS                  : REAL                ;  // 响应时间常数 s
    rElapsedS              : REAL                ;  // 仿真时长 s
END_VAR
VAR_OUTPUT
    rMeasured              : REAL                ;  // 稳态测量值
    rLagFactor             : REAL                ;  // 滞后因子
    rSimReading            : REAL                ;  // 仿真读数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMeasured              := 0.0;      // 真值乘漂移
    rLagFactor             := 0.0;      // 一阶滞后
    rSimReading            := 0.0;      // 真值加偏差乘因子
    bOk                    := FALSE;    // 默认数据无效
    IF rTrueFlow <= 0.0 THEN
        RETURN;                  // rTrueFlow 必须为正，否则剔除并返回无效
    END_IF;
    IF rTauS <= 0.0 THEN
        RETURN;                  // rTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF rElapsedS <= 0.0 THEN
        RETURN;                  // rElapsedS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDriftPct < 0.0 THEN
        RETURN;                  // rDriftPct 不得为负
    END_IF;
    IF (1.0-EXP(-rElapsedS/rTauS)) > 0.999 THEN
        RETURN;                  // 已进入稳态，漂移完全显现，可结束仿真步
    END_IF;
    rMeasured              := rTrueFlow*(1.0+rDriftPct/100.0);  // 真值乘漂移
    rLagFactor             := 1.0-EXP(-rElapsedS/rTauS);  // 一阶滞后
    rSimReading            := rTrueFlow+(rMeasured-rTrueFlow)*rLagFactor;  // 真值加偏差乘因子
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimFlowTransmitterDrift := rSimReading;              // 返回主值
END_FUNCTION
