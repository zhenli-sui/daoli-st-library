(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanopenHeartbeatFrameWatch
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·CANopen 帧层
 * 功能 (Function)       :
 *   心跳/节点守护超时监督。消费者时间×倍数即超时门限，超时判节点失联。心跳与节点
 *   守护的差别在于：心跳由生产者主动发，守护由主站轮询触发——把守护的 RTR 当心跳去
 *   等，会永远等不到，表现为「节点明明在跑却报离线」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CiA 301 V4.2.0 CANopen Application Layer and Communication Profile（SDO 分段传输第 7.2.4 节、PDO 映射第 7.2.2 节、EMCY 第 7.2.7 节、NMT 第 7.2.8 节、SYNC 第 7.2.5 节、LSS 第 7.2.10 节、预定义连接集 COB-ID 分配第 7.1.2 节）；CiA 302 附加协议；ISO 11898-1 数据链路层
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与位运算，
 *                         零厂商私有库；不碰硬件收发，只做报文语义与字段换算
 * 接口约定 (Contract)   : 字节一律用 0~255 的 INT 传递，不引入 BYTE/STRING，
 *                         避免各平台字节序与编码差异；越界返回确定值并置无效位
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   timeout = producer_ms · factor（factor 常用 2~3）；elapsed = now - last
//   elapsed > timeout → 失联；> timeout·0.8 提前给「临近超时」提示
// 调用示例 / usage:
//   bTo := FC_DL_CanopenHeartbeatFrameWatch(nNowMs := 125000, nLastBeatMs := 123000,
//          nProducerMs := 1000, nFactor := 2, nElapsedMs => nEl, nTimeoutMs => nTo,
//          bTimeout => bTo, bNearTimeout => bNr);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanopenHeartbeatFrameWatch : BOOL
VAR_INPUT
    nNowMs      : DINT;   // 当前时基 [ms]
    nLastBeatMs : DINT;   // 上次心跳时基 [ms]
    nProducerMs : INT;    // 生产者心跳周期 [ms]
    nFactor     : INT;    // 超时倍数 [1..10]
END_VAR
VAR_OUTPUT
    nElapsedMs    : DINT;   // 已过时间 [ms]
    nTimeoutMs    : DINT;   // 超时门限 [ms]
    bTimeout      : BOOL;   // 失联
    bNearTimeout  : BOOL;   // 临近超时（>80%）
END_VAR
VAR
    rEl : REAL;
    rTo : REAL;
END_VAR

// 段 1｜预置
nElapsedMs := 0;
nTimeoutMs := 0;
bTimeout := FALSE;
bNearTimeout := FALSE;
FC_DL_CanopenHeartbeatFrameWatch := FALSE;

// 段 2｜参数闸
IF (nProducerMs <= 0) OR (nFactor < 1) THEN
    bTimeout := TRUE;    // 配置错按失联处理，宁停勿带病运行
    RETURN;
END_IF;

// 段 3｜时基差（时基回绕时按 0 处理，避免负差放大）
nElapsedMs := nNowMs - nLastBeatMs;
IF nElapsedMs < 0 THEN
    nElapsedMs := 0;
END_IF;
nTimeoutMs := nProducerMs * nFactor;

// 段 4｜判超时
rEl := DINT_TO_REAL(nElapsedMs);
rTo := DINT_TO_REAL(nTimeoutMs);
IF rEl > rTo THEN
    bTimeout := TRUE;
ELSIF rEl > rTo * 0.8 THEN
    bNearTimeout := TRUE;
END_IF;
FC_DL_CanopenHeartbeatFrameWatch := bTimeout;
END_FUNCTION
