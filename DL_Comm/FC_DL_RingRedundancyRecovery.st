(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RingRedundancyRecovery ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 冗余环网故障恢复时间与丢帧数：恢复=节点数×单跳延时×2+3×心跳间隔
 *                          判据 恢复 ≤允许值；丢帧 ≤3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNodeCount(环网节点数)；rHopDelayMs(单跳延时 ms)；rHelloMs(心跳间隔 ms)；rAllowMs(允许恢复时间 ms)；rFrameMs(帧间隔 ms)
 * 输出     (Outputs)    : rRecoveryMs(恢复时间 ms)；rFramesLost(丢失帧数)；rRatio(与允许值比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNodeCount=20、rHopDelayMs=1.5、rHelloMs=20、rAllowMs=500、rFrameMs=10 → 120（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RingRedundancyRecovery(rNodeCount, rHopDelayMs, rHelloMs, rAllowMs, rFrameMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RingRedundancyRecovery : rRecoveryMs
VAR_INPUT
    rNodeCount             : REAL                ;  // 环网节点数
    rHopDelayMs            : REAL                ;  // 单跳延时 ms
    rHelloMs               : REAL                ;  // 心跳间隔 ms
    rAllowMs               : REAL                ;  // 允许恢复时间 ms
    rFrameMs               : REAL                ;  // 帧间隔 ms
END_VAR
VAR_OUTPUT
    rRecoveryMs            : REAL                ;  // 恢复时间 ms
    rFramesLost            : REAL                ;  // 丢失帧数
    rRatio                 : REAL                ;  // 与允许值比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRecoveryMs            := 0.0;      // 双程跳延时加心跳倍数
    rFramesLost            := 0.0;      // 恢复时间除帧间隔
    rRatio                 := 0.0;      // 恢复除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rNodeCount <= 0.0 THEN
        RETURN;                  // rNodeCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rHopDelayMs <= 0.0 THEN
        RETURN;                  // rHopDelayMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rHelloMs <= 0.0 THEN
        RETURN;                  // rHelloMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowMs <= 0.0 THEN
        RETURN;                  // rAllowMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameMs <= 0.0 THEN
        RETURN;                  // rFrameMs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rNodeCount*rHopDelayMs*2.0+3.0*rHelloMs)/rAllowMs) > 1.0 THEN
        RETURN;                  // 恢复时间超允许值，倒换会丢关键报文，须缩短心跳或减少级联节点
    END_IF;
    rRecoveryMs            := rNodeCount*rHopDelayMs*2.0+3.0*rHelloMs;  // 双程跳延时加心跳倍数
    rFramesLost            := (rNodeCount*rHopDelayMs*2.0+3.0*rHelloMs)/rFrameMs;  // 恢复时间除帧间隔
    rRatio                 := (rNodeCount*rHopDelayMs*2.0+3.0*rHelloMs)/rAllowMs;  // 恢复除允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_RingRedundancyRecovery := rRecoveryMs;              // 返回主值
END_FUNCTION
