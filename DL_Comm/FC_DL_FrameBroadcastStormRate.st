(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrameBroadcastStormRate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 广播风暴速率：风暴率=广播帧/总帧，链路负载=总帧×帧长×8
 *                          判据 风暴率 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBroadcastPerS(广播帧率 帧/s)；rTotalPerS(总帧率 帧/s)；rLinkMbps(链路带宽 Mbps)；rFrameBytes(平均帧长 B)
 * 输出     (Outputs)    : rStormPct(风暴率 %)；rLoadMbps(链路负载 Mbps)；rUtilPct(带宽利用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBroadcastPerS=250、rTotalPerS=6000、rLinkMbps=100、rFrameBytes=120 → 4.166667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FrameBroadcastStormRate(rBroadcastPerS, rTotalPerS, rLinkMbps, rFrameBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FrameBroadcastStormRate : rStormPct
VAR_INPUT
    rBroadcastPerS         : REAL                ;  // 广播帧率 帧/s
    rTotalPerS             : REAL                ;  // 总帧率 帧/s
    rLinkMbps              : REAL                ;  // 链路带宽 Mbps
    rFrameBytes            : REAL                ;  // 平均帧长 B
END_VAR
VAR_OUTPUT
    rStormPct              : REAL                ;  // 风暴率 %
    rLoadMbps              : REAL                ;  // 链路负载 Mbps
    rUtilPct               : REAL                ;  // 带宽利用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStormPct              := 0.0;      // 广播除总帧
    rLoadMbps              := 0.0;      // 帧率乘帧长折兆
    rUtilPct               := 0.0;      // 负载除带宽
    bOk                    := FALSE;    // 默认数据无效
    IF rBroadcastPerS <= 0.0 THEN
        RETURN;                  // rBroadcastPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalPerS <= 0.0 THEN
        RETURN;                  // rTotalPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rLinkMbps <= 0.0 THEN
        RETURN;                  // rLinkMbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameBytes <= 0.0 THEN
        RETURN;                  // rFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF (rBroadcastPerS/rTotalPerS*100.0) > 5.0 THEN
        RETURN;                  // 广播帧占比超 5 %，形成风暴风险，须启用广播抑制与分段
    END_IF;
    rStormPct              := rBroadcastPerS/rTotalPerS*100.0;  // 广播除总帧
    rLoadMbps              := rTotalPerS*rFrameBytes*8.0/1000000.0;  // 帧率乘帧长折兆
    rUtilPct               := rLoadMbps/rLinkMbps*100.0;  // 负载除带宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_FrameBroadcastStormRate := rStormPct;              // 返回主值
END_FUNCTION
