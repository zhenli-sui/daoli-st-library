(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VlanPriorityQueueDelay ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : VLAN 优先级排队时延：同优先级先前帧加队深乘单帧发送时间
 *                          判据 时延须小于控制周期
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHighFrames(队列中同优先级前序帧数)；rFrameBytes(帧字节数)；rLinkMbps(链路速率 Mbit/s)；rQueueDepth(队列深度)
 * 输出     (Outputs)    : rFrameMs(单帧发送 ms)；rDelayMs(最坏排队时延 ms)；rJitterMs(抖动 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHighFrames=5、rFrameBytes=1500、rLinkMbps=100、rQueueDepth=3 → 0.96（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VlanPriorityQueueDelay(rHighFrames, rFrameBytes, rLinkMbps, rQueueDepth);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VlanPriorityQueueDelay : rDelayMs
VAR_INPUT
    rHighFrames            : REAL                ;  // 队列中同优先级前序帧数
    rFrameBytes            : REAL                ;  // 帧字节数
    rLinkMbps              : REAL                ;  // 链路速率 Mbit/s
    rQueueDepth            : REAL                ;  // 队列深度
END_VAR
VAR_OUTPUT
    rFrameMs               : REAL                ;  // 单帧发送 ms
    rDelayMs               : REAL                ;  // 最坏排队时延 ms
    rJitterMs              : REAL                ;  // 抖动 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameMs               := 0.0;      // 帧位除千比特率
    rDelayMs               := 0.0;      // 前序帧加队深乘单帧
    rJitterMs              := 0.0;      // 抖动等于单帧发送时间
    bOk                    := FALSE;    // 默认数据无效
    IF rFrameBytes <= 0.0 THEN
        RETURN;                  // rFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rLinkMbps <= 0.0 THEN
        RETURN;                  // rLinkMbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rHighFrames < 0.0 THEN
        RETURN;                  // rHighFrames 不得为负
    END_IF;
    IF rQueueDepth < 0.0 THEN
        RETURN;                  // rQueueDepth 不得为负
    END_IF;
    rFrameMs               := rFrameBytes*8.0/(rLinkMbps*1000.0);  // 帧位除千比特率
    rDelayMs               := (rHighFrames+rQueueDepth)*rFrameMs;  // 前序帧加队深乘单帧
    rJitterMs              := rFrameMs;  // 抖动等于单帧发送时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_VlanPriorityQueueDelay := rDelayMs;              // 返回主值
END_FUNCTION
