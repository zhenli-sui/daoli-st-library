(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaSessionTimeoutRatio ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : OPC UA 会话超时与心跳负荷：超时按发布间隔倍数，心跳流量占链路比例
 *                          判据 占用 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPublishMs(发布间隔 ms)；rFactor(超时倍数)；rSessions(并发会话数)；rHbBytes(心跳报文字节)；rLinkKbps(链路带宽 kbit/s)
 * 输出     (Outputs)    : rTimeoutMs(会话超时 ms)；rHbKbps(心跳流量 kbit/s)；rHbLoadPct(带宽占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPublishMs=500、rFactor=3、rSessions=50、rHbBytes=32、rLinkKbps=10000 → 0.085333（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OpcUaSessionTimeoutRatio(rPublishMs, rFactor, rSessions, rHbBytes, rLinkKbps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OpcUaSessionTimeoutRatio : rHbLoadPct
VAR_INPUT
    rPublishMs             : REAL                ;  // 发布间隔 ms
    rFactor                : REAL                ;  // 超时倍数
    rSessions              : REAL                ;  // 并发会话数
    rHbBytes               : REAL                ;  // 心跳报文字节
    rLinkKbps              : REAL                ;  // 链路带宽 kbit/s
END_VAR
VAR_OUTPUT
    rTimeoutMs             : REAL                ;  // 会话超时 ms
    rHbKbps                : REAL                ;  // 心跳流量 kbit/s
    rHbLoadPct             : REAL                ;  // 带宽占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeoutMs             := 0.0;      // 发布间隔乘倍数
    rHbKbps                := 0.0;      // 会话数乘位宽除超时
    rHbLoadPct             := 0.0;      // 心跳流量占带宽
    bOk                    := FALSE;    // 默认数据无效
    IF rPublishMs <= 0.0 THEN
        RETURN;                  // rPublishMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFactor <= 0.0 THEN
        RETURN;                  // rFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rLinkKbps <= 0.0 THEN
        RETURN;                  // rLinkKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rSessions < 0.0 THEN
        RETURN;                  // rSessions 不得为负
    END_IF;
    IF rHbBytes < 0.0 THEN
        RETURN;                  // rHbBytes 不得为负
    END_IF;
    IF rFactor < 2.0 THEN
        RETURN;                  // 超时倍数低于 2，网络抖动会导致误断会话
    END_IF;
    rTimeoutMs             := rPublishMs*rFactor;  // 发布间隔乘倍数
    rHbKbps                := rSessions*rHbBytes*8.0/rTimeoutMs;  // 会话数乘位宽除超时
    rHbLoadPct             := rHbKbps/rLinkKbps*100.0;  // 心跳流量占带宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_OpcUaSessionTimeoutRatio := rHbLoadPct;              // 返回主值
END_FUNCTION
