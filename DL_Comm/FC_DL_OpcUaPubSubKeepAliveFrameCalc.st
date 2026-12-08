(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaPubSubKeepAliveFrameCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   OPC UA PubSub 保活（KeepAlive）周期与超时判定。
 *   规范建议 KeepAliveCount = PublishingInterval 的整数倍，缺省 5 倍；
 *   本件按发布间隔、保活倍数算出保活周期与订阅超时，并判定当前静默是否已超时。
 *   超时阈值取 2 倍保活周期——单次丢保活不应立即判死，连续两次才算链路失联。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 14 KeepAlive 与 PublishingInterval 关系的公开描述；2 倍阈值取工程惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 间隔 10..60000 ms；倍数 1..100；静默时长 0..3600000 ms
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nPublishIntervalMs : DINT   ｜ 发布间隔 ms
// [IN  ] nKeepAliveFactor : DINT   ｜ 保活倍数（缺省 5）
// [IN  ] nSilenceMs       : DINT   ｜ 距上次消息的静默时长 ms
// [OUT ] nKeepAliveMs     : DINT   ｜ 保活周期 ms
// [OUT ] nTimeoutMs       : DINT   ｜ 订阅超时阈值 ms
// [OUT ] bTimeout         : BOOL   ｜ 已超时
// [OUT ] bNearTimeout     : BOOL   ｜ 已达 1 倍保活周期（预警）
// [OUT ] bOk              : BOOL   ｜ 参数合法
// 计算口径 / formula: keepalive = interval * factor；timeout = keepalive * 2；timeout if silence > timeout
// 调用示例 / usage:
//   bOk := FC_DL_OpcUaPubSubKeepAliveFrameCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaPubSubKeepAliveFrameCalc : BOOL
VAR_INPUT
    nPublishIntervalMs : DINT   ;  // 发布间隔 ms
    nKeepAliveFactor : DINT   ;  // 保活倍数（缺省 5）
    nSilenceMs     : DINT   ;  // 距上次消息的静默时长 ms

END_VAR
VAR_OUTPUT
    nKeepAliveMs   : DINT   ;  // 保活周期 ms
    nTimeoutMs     : DINT   ;  // 订阅超时阈值 ms
    bTimeout       : BOOL   ;  // 已超时
    bNearTimeout   : BOOL   ;  // 已达 1 倍保活周期（预警）
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR CONSTANT
    DL_PUBSUB_TIMEOUT_MUL : DINT   := 2            ;  // 超时取保活周期的倍数

END_VAR
    bOk := FALSE;
    bTimeout := FALSE;
    bNearTimeout := FALSE;
    nKeepAliveMs := 0;
    nTimeoutMs := 0;

    // 间隔与倍数都必须为正，否则算出的保活周期无意义
    IF (nPublishIntervalMs < 10) OR (nPublishIntervalMs > 60000) THEN
        RETURN;
    END_IF;
    IF (nKeepAliveFactor < 1) OR (nKeepAliveFactor > 100) THEN
        RETURN;
    END_IF;

    // 保活周期 = 发布间隔 × 倍数；超过 32 位上限前先钳位，避免溢出成负值
    IF nPublishIntervalMs > 30000 AND nKeepAliveFactor > 60 THEN
        nKeepAliveMs := 1800000;   // 30 min 封顶
    ELSE
        nKeepAliveMs := nPublishIntervalMs * nKeepAliveFactor;
    END_IF;

    nTimeoutMs := nKeepAliveMs * DL_PUBSUB_TIMEOUT_MUL;

    // 预警：静默已过一个保活周期但未到两倍，属"该来没来"，先提示不判死
    IF nSilenceMs >= nKeepAliveMs THEN
        bNearTimeout := TRUE;
    END_IF;

    // 超时：静默超过两倍保活周期，按链路失联处理
    IF nSilenceMs > nTimeoutMs THEN
        bTimeout := TRUE;
    END_IF;

    bOk := TRUE;
    FC_DL_OpcUaPubSubKeepAliveFrameCalc := bOk;
END_FUNCTION
