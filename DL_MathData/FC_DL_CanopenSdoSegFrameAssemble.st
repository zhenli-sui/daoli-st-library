(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanopenSdoSegFrameAssemble
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·CANopen 帧层
 * 功能 (Function)       :
 *   SDO 分段传输（segment）帧头解析：从命令字节拆出 toggle 位、未用字节数 n 与
 *   后续位 c，算出本段有效载荷长度。分段传输是 SDO 最易出错的一段：n 只在最后一段
 *   有意义，非末段若按 n 截断会把有效数据当填充丢掉；toggle 位不交替，从站会回
 *   0x05030000（toggle bit not alternated）。本件只做解析与校验，不保存跨帧状态。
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
//   cmd bit7..5 = ccs/scs；bit4 = toggle；bit3..1 = n（0..7 未用字节）；bit0 = c（1=还有后续）
//   有效载荷 = 7 - n；n 仅最后一段（c=0）允许非 0
// 调用示例 / usage:
//   nPl := FC_DL_CanopenSdoSegFrameAssemble(nCmdByte := 16#01, nFrameBytes := 8,
//          nPayloadBytes => nP, bToggle => bT, bLast => bL, bValid => bOk);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanopenSdoSegFrameAssemble : INT
VAR_INPUT
    nCmdByte    : INT;   // 分段帧命令字节 [0..255]
    nFrameBytes : INT;   // 实收字节数（含命令字节）[1..8]
END_VAR
VAR_OUTPUT
    nPayloadBytes : INT;    // 本段有效载荷字节 [0..7]
    nUnusedBytes  : INT;    // 未用字节 n [0..7]
    bToggle       : BOOL;   // toggle 位 / toggle
    bLast         : BOOL;   // 末段（c=0）/ last segment
    bValid        : BOOL;   // 帧合法 / valid
END_VAR
VAR CONSTANT
    DL_MASK7 : INT := 7;    // 三位掩码
END_VAR
VAR
    n : INT;   // 未用字节数
END_VAR

// 段 1｜预置
nPayloadBytes := 0;
nUnusedBytes := 0;
bToggle := FALSE;
bLast := FALSE;
bValid := FALSE;

// 段 2｜范围闸
IF (nCmdByte < 0) OR (nCmdByte > 255) THEN
    RETURN;
END_IF;
IF (nFrameBytes < 1) OR (nFrameBytes > 8) THEN
    RETURN;
END_IF;

// 段 3｜位域拆分
bToggle := (nCmdByte AND 16) <> 0;              // bit4
n := (nCmdByte / 2) AND DL_MASK7;               // bit3..1
bLast := (nCmdByte AND 1) = 0;                  // bit0 取反为「还有后续」
nUnusedBytes := n;

// 段 4｜合法性：非末段 n 必须为 0；末段 n<=7 且载荷 = 7-n
IF bLast THEN
    IF n > DL_MASK7 THEN
        RETURN;
    END_IF;
    nPayloadBytes := DL_MASK7 - n;
ELSE
    IF n <> 0 THEN
        RETURN;    // 非末段带填充即组帧错
    END_IF;
    nPayloadBytes := DL_MASK7;
END_IF;

// 段 5｜载荷不得超出实收字节
IF nPayloadBytes > (nFrameBytes - 1) THEN
    RETURN;
END_IF;
bValid := TRUE;
FC_DL_CanopenSdoSegFrameAssemble := nPayloadBytes;
END_FUNCTION
