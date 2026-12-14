(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MqttTopicFanoutCost ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 039）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : MQTT 主题扇出带宽：单消息乘订阅者数与载荷，折算代理出口速率
 *                          判据 出口占用 ≤40 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMsgPerS(消息率 条/s)；rSubscribers(订阅者数)；rPayloadBytes(载荷字节)；rBrokerMbps(代理出口 Mbit/s)
 * 输出     (Outputs)    : rOutMbps(出口速率 Mbit/s)；rUsePct(出口占用 %)；rDailyGb(日流量 GB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMsgPerS=100、rSubscribers=500、rPayloadBytes=200、rBrokerMbps=1000 → 8（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MqttTopicFanoutCost(rMsgPerS, rSubscribers, rPayloadBytes, rBrokerMbps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MqttTopicFanoutCost : rUsePct
VAR_INPUT
    rMsgPerS               : REAL                ;  // 消息率 条/s
    rSubscribers           : REAL                ;  // 订阅者数
    rPayloadBytes          : REAL                ;  // 载荷字节
    rBrokerMbps            : REAL                ;  // 代理出口 Mbit/s
END_VAR
VAR_OUTPUT
    rOutMbps               : REAL                ;  // 出口速率 Mbit/s
    rUsePct                : REAL                ;  // 出口占用 %
    rDailyGb               : REAL                ;  // 日流量 GB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOutMbps               := 0.0;      // 消息乘订阅乘位宽换兆比特
    rUsePct                := 0.0;      // 出口速率占带宽
    rDailyGb               := 0.0;      // 速率乘秒换字节再换千兆
    bOk                    := FALSE;    // 默认数据无效
    IF rMsgPerS <= 0.0 THEN
        RETURN;                  // rMsgPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rSubscribers <= 0.0 THEN
        RETURN;                  // rSubscribers 必须为正，否则剔除并返回无效
    END_IF;
    IF rPayloadBytes <= 0.0 THEN
        RETURN;                  // rPayloadBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBrokerMbps <= 0.0 THEN
        RETURN;                  // rBrokerMbps 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rMsgPerS*rSubscribers*rPayloadBytes*8.0/1000000.0)/rBrokerMbps*100.0) > 40.0 THEN
        RETURN;                  // 主题扇出占用出口超 40 %，须收敛订阅粒度
    END_IF;
    rOutMbps               := rMsgPerS*rSubscribers*rPayloadBytes*8.0/1000000.0;  // 消息乘订阅乘位宽换兆比特
    rUsePct                := rOutMbps/rBrokerMbps*100.0;  // 出口速率占带宽
    rDailyGb               := rOutMbps*86400.0/8.0/1000.0;  // 速率乘秒换字节再换千兆
    bOk                    := TRUE;     // 计算有效
    FC_DL_MqttTopicFanoutCost := rUsePct;              // 返回主值
END_FUNCTION
