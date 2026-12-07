(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipServiceReplyStatusClassify
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   把 CIP 应答里的「通用状态码」（General Status，1 字节）翻译成可执行处置：
 *   分档 + 是否可重试 + 是否需人工 + 是否连接级故障。
 *   ① 分档只按"故障归属"分，不按严重度分：请求格式错、路径错、属性错、状态冲突、
 *      权限不足、资源不足、连接故障——归属不同，处置动作完全不同；
 *   ② **可重试 ≠ 可忽略**：0x06（部分传输）可整包重发，0x07（连接丢失）只能重连，
 *      0x02（资源不足）要退避，0x0C/0x10（状态冲突）重试一万次也不会成功；
 *   ③ 未列入的码一律输出"未知"，并置 bNeedRaw=TRUE 让上位记录原始码——
 *      瞎猜成"服务不支持"会把一次路径配错误诊成设备不兼容，最费时间。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 3-5.6 节
 *                         （General Status Codes 表）与第 3-5.6.2 节（扩展状态）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : nStatus 取 0..255；本件不解析扩展状态字（另件处理）
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nStatus   : INT ｜ 应答通用状态码 0x00..0xFF
// [OUT] nClass    : INT ｜ 分档 0=成功 1=请求/路径 2=属性/权限 3=状态冲突 4=资源 5=连接 6=未知
// [OUT] bRetryable: BOOL ｜ 原样重发是否有意义
// [OUT] bReconnect: BOOL ｜ 是否必须重建连接（连接级）
// [OUT] bNeedHuman: BOOL ｜ 是否需人工改配置（重试无解）
// [OUT] bNeedRaw  : BOOL ｜ 是否应记录原始码（未识别）
// [RET] bOk       : BOOL ｜ TRUE = 无错（状态 0）
// 计算口径 / formula: 查表；class 由码段决定，重试位与人工位互斥
// 调用示例 / usage:
//   bOk := FC_DL_EnipServiceReplyStatusClassify(nStatus := 16#05, nClass => nC,
//            bRetryable => bR, bReconnect => bCn, bNeedHuman => bH, bNeedRaw => bN);
//   // 0x05 路径目标不存在 → nClass=1，不可重试，需人工核对 EDS 实例号
// 扫描周期 / scan:  每个应答调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipServiceReplyStatusClassify : BOOL
VAR_INPUT
    nStatus    : INT;     // 通用状态码 / General status
END_VAR
VAR_OUTPUT
    nClass     : INT;     // 分档 / Fault domain
    bRetryable : BOOL;    // 可重发 / Retryable as-is
    bReconnect : BOOL;    // 需重连 / Reconnect required
    bNeedHuman : BOOL;    // 需人工 / Manual fix required
    bNeedRaw   : BOOL;    // 需记原始码 / Keep raw code
END_VAR
VAR
    n         : INT;      // 归一化码 / normalized code
END_VAR

FC_DL_EnipServiceReplyStatusClassify := FALSE;
nClass := 6; bRetryable := FALSE; bReconnect := FALSE; bNeedHuman := FALSE; bNeedRaw := TRUE;

// 段 1｜入参保护：负值/超 255 一律按未知处理，不夹紧成 0（夹紧会把错答读成成功）
IF (nStatus < 0) OR (nStatus > 255) THEN
    nClass := 6;
    bNeedRaw := TRUE;
    RETURN;
END_IF;
n := nStatus;

IF n = 0 THEN
    // 成功
    nClass := 0;
    bNeedRaw := FALSE;
    FC_DL_EnipServiceReplyStatusClassify := TRUE;
    RETURN;
END_IF;

CASE n OF
    16#01:                                  // 连接失败：链路在但连不通
        nClass := 5; bReconnect := TRUE;
    16#02:                                  // 资源不足：对端缓冲/会话满
        nClass := 4; bRetryable := TRUE;    // 必须退避后重试
    16#03:                                  // 参数值非法
        nClass := 1; bNeedHuman := TRUE;
    16#04:                                  // 路径段错（段类型码非法）
        nClass := 1; bNeedHuman := TRUE;
    16#05:                                  // 路径目标不存在（类/实例号错）
        nClass := 1; bNeedHuman := TRUE;
    16#06:                                  // 部分传输：应答未取完
        nClass := 4; bRetryable := TRUE;
    16#07:                                  // 连接丢失
        nClass := 5; bReconnect := TRUE;
    16#08:                                  // 服务不支持（对端对象无此服务）
        nClass := 1; bNeedHuman := TRUE;
    16#09:                                  // 属性值非法
        nClass := 2; bNeedHuman := TRUE;
    16#0A:                                  // 属性列表错
        nClass := 2; bNeedHuman := TRUE;
    16#0B:                                  // 已处于请求状态
        nClass := 3; bNeedHuman := TRUE;    // 重发无意义
    16#0C:                                  // 对象状态冲突
        nClass := 3; bNeedHuman := TRUE;
    16#0D:                                  // 对象已存在
        nClass := 3; bNeedHuman := TRUE;
    16#0E:                                  // 属性不可写
        nClass := 2; bNeedHuman := TRUE;
    16#0F:                                  // 权限不足
        nClass := 2; bNeedHuman := TRUE;
    16#10:                                  // 设备状态冲突
        nClass := 3; bNeedHuman := TRUE;
    16#11:                                  // 应答数据过大
        nClass := 4; bNeedHuman := TRUE;    // 须改分段策略，不能原样重发
    16#13:                                  // 数据不足（报文被截）
        nClass := 1; bNeedHuman := TRUE;
    16#14:                                  // 属性不支持
        nClass := 2; bNeedHuman := TRUE;
    16#15:                                  // 数据过多
        nClass := 1; bNeedHuman := TRUE;
    16#16:                                  // 对象不存在
        nClass := 1; bNeedHuman := TRUE;
    16#19:                                  // 存储失败（掉电保存失败）：重发通常可过
        nClass := 3; bRetryable := TRUE;
    16#1A:                                  // 路由失败（跨网段）
        nClass := 5; bNeedHuman := TRUE;
    16#1B:                                  // 请求报文过大
        nClass := 1; bNeedHuman := TRUE;
    16#1C:                                  // 连接丢失（发送侧观察到）
        nClass := 5; bReconnect := TRUE;
    16#1E:                                  // 内嵌服务返回错：须看扩展状态
        nClass := 1; bNeedRaw := TRUE;
    16#20:                                  // 连接相关故障
        nClass := 5; bReconnect := TRUE;
ELSE
    // 未列入：保留原始码，交由上位日志比对 EDS/厂商手册
    nClass := 6;
    bNeedRaw := TRUE;
END_CASE;

// 段 2｜互斥收口：可重发与需人工不得同时为真（否则上位会陷入"重试+等人"死循环）
IF bNeedHuman THEN
    bRetryable := FALSE;
END_IF;

FC_DL_EnipServiceReplyStatusClassify := FALSE;
END_FUNCTION
