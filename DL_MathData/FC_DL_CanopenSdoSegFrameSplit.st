(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanopenSdoSegFrameSplit
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·CANopen 帧层
 * 功能 (Function)       :
 *   SDO 分段传输的发送侧：给定总长度与段序号，算段数、本段载荷、填充数与命令字节。
 *   toggle 位必须按段序号交替（首段 0、次段 1），末段的 c 位清 0 且 n 填填充数。
 *   很多自研从站就错在「末段 c 仍为 1」，主站会一直等下一段直到超时。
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
//   段数 = ceil(L/7)；本段载荷 = min(7, L - 7·idx)；n = 7 - 载荷（仅末段可能非 0）
//   cmd = toggle·16 + n·2 + c，c = (idx < 段数-1)
// 调用示例 / usage:
//   nCmd := FC_DL_CanopenSdoSegFrameSplit(nTotalBytes := 20, nSegIndex := 2,
//           nSegCount => nCnt, nPayloadBytes => nP, nUnusedBytes => nU,
//           nCmdByte => nCmd, bLast => bL);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanopenSdoSegFrameSplit : INT
VAR_INPUT
    nTotalBytes : INT;   // 待传输总字节 [1..N]
    nSegIndex   : INT;   // 段序号，从 0 起
END_VAR
VAR_OUTPUT
    nSegCount     : INT;    // 总段数
    nPayloadBytes : INT;    // 本段载荷字节 [1..7]
    nUnusedBytes  : INT;    // 本段填充字节 [0..6]
    nCmdByte      : INT;    // 命令字节 [0..255]
    bLast         : BOOL;   // 末段 / last
    bValid        : BOOL;   // 入参合法 / valid
END_VAR
VAR CONSTANT
    DL_SEVEN : INT := 7;    // 每段载荷上限
END_VAR
VAR
    nRest : INT;   // 本段剩余字节
END_VAR

// 段 1｜预置
nSegCount := 0;
nPayloadBytes := 0;
nUnusedBytes := 0;
nCmdByte := 0;
bLast := FALSE;
bValid := FALSE;

// 段 2｜入参闸
IF (nTotalBytes < 1) OR (nSegIndex < 0) THEN
    RETURN;
END_IF;

// 段 3｜段数（向上取整）与序号范围
nSegCount := (nTotalBytes + DL_SEVEN - 1) / DL_SEVEN;
IF nSegIndex >= nSegCount THEN
    RETURN;
END_IF;

// 段 4｜本段载荷与填充
nRest := nTotalBytes - nSegIndex * DL_SEVEN;
IF nRest >= DL_SEVEN THEN
    nPayloadBytes := DL_SEVEN;
ELSE
    nPayloadBytes := nRest;
END_IF;
nUnusedBytes := DL_SEVEN - nPayloadBytes;
bLast := (nSegIndex = nSegCount - 1);

// 段 5｜命令字节：toggle 交替 + n 左移一位 + 末段清 c
nCmdByte := DL_SEVEN * 0;    // 清零，避免沿用上次值
IF (nSegIndex MOD 2) = 1 THEN
    nCmdByte := nCmdByte + 16;    // toggle=1
END_IF;
nCmdByte := nCmdByte + nUnusedBytes * 2;
IF NOT bLast THEN
    nCmdByte := nCmdByte + 1;    // c=1，还有后续
END_IF;
bValid := TRUE;
FC_DL_CanopenSdoSegFrameSplit := nCmdByte;
END_FUNCTION
