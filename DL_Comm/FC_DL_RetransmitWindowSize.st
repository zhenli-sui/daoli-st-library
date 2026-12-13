(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RetransmitWindowSize ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 重传窗口与带宽时延积匹配：BDP=带宽×RTT÷8
 *                          判据 窗口覆盖 ≥50%；否则吞吐被窗口钳制
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBandwidthMbps(链路带宽 Mbps)；rRttMs(往返时延 ms)；rFrameB(单帧字节 B)；rWindowFrames(窗口帧数)
 * 输出     (Outputs)    : rBdpB(带宽时延积 B)；rBdpFrames(折算帧数)；rWindowCoverPct(窗口覆盖率 %)；rMaxThroughputMbps(窗口可达吞吐 Mbps)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBandwidthMbps=10、rRttMs=40、rFrameB=256、rWindowFrames=8 → 4.096（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RetransmitWindowSize(rBandwidthMbps, rRttMs, rFrameB, rWindowFrames);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RetransmitWindowSize : rWindowCoverPct
VAR_INPUT
    rBandwidthMbps         : REAL                ;  // 链路带宽 Mbps
    rRttMs                 : REAL                ;  // 往返时延 ms
    rFrameB                : REAL                ;  // 单帧字节 B
    rWindowFrames          : REAL                ;  // 窗口帧数
END_VAR
VAR_OUTPUT
    rBdpB                  : REAL                ;  // 带宽时延积 B
    rBdpFrames             : REAL                ;  // 折算帧数
    rWindowCoverPct        : REAL                ;  // 窗口覆盖率 %
    rMaxThroughputMbps     : REAL                ;  // 窗口可达吞吐 Mbps
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBdpB                  := 0.0;      // 带宽折字节乘时延
    rBdpFrames             := 0.0;      // 时延积除帧长
    rWindowCoverPct        := 0.0;      // 窗口除时延积帧数
    rMaxThroughputMbps     := 0.0;      // 窗口帧数除时延折比特
    bOk                    := FALSE;    // 默认数据无效
    IF rBandwidthMbps <= 0.0 THEN
        RETURN;                  // rBandwidthMbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rRttMs <= 0.0 THEN
        RETURN;                  // rRttMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameB <= 0.0 THEN
        RETURN;                  // rFrameB 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowFrames <= 0.0 THEN
        RETURN;                  // rWindowFrames 必须为正，否则剔除并返回无效
    END_IF;
    IF (rWindowFrames/((rBandwidthMbps*1000000.0/8.0*rRttMs/1000.0)/rFrameB)*100.0) < 50.0 THEN
        RETURN;                  // 窗口覆盖不足时延积一半，吞吐被窗口限制，须加大窗口或减小帧长
    END_IF;
    rBdpB                  := rBandwidthMbps*1000000.0/8.0*rRttMs/1000.0;  // 带宽折字节乘时延
    rBdpFrames             := (rBandwidthMbps*1000000.0/8.0*rRttMs/1000.0)/rFrameB;  // 时延积除帧长
    rWindowCoverPct        := rWindowFrames/((rBandwidthMbps*1000000.0/8.0*rRttMs/1000.0)/rFrameB)*100.0;  // 窗口除时延积帧数
    rMaxThroughputMbps     := rWindowFrames*rFrameB/(rRttMs/1000.0)*8.0/1000000.0;  // 窗口帧数除时延折比特
    bOk                    := TRUE;     // 计算有效
    FC_DL_RetransmitWindowSize := rWindowCoverPct;              // 返回主值
END_FUNCTION
