(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanopenPdoFrameUnpack
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·CANopen 帧层
 * 功能 (Function)       :
 *   PDO 解包的定位件：给定前面各项累计位长与当前项位长，算当前项在 8 字节帧内的
 *   字节偏移、字节内起始位与是否跨字节。跨字节项（如 12 位模拟量打包）必须按位拼装，
 *   按字节直接取会拿到相邻两路的半截值——这类错误在数值上「看起来合理」，最难查。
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
//   bit_offset = nBitsBefore；byte_offset = bit_offset / 8；bit_in_byte = bit_offset MOD 8
//   bCrossByte = (bit_in_byte + nItemBits) > 8；bAligned = (bit_in_byte = 0)
// 调用示例 / usage:
//   nBo := FC_DL_CanopenPdoFrameUnpack(nBitsBefore := 12, nItemBits := 12,
//          nByteOffset => nBy, nBitInByte => nBb, bCrossByte => bCb, bInRange => bOk);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanopenPdoFrameUnpack : INT
VAR_INPUT
    nBitsBefore : INT;   // 前面各项累计位长 [bit]
    nItemBits   : INT;   // 当前项位长 [bit]
END_VAR
VAR_OUTPUT
    nByteOffset : INT;    // 起始字节偏移 [0..7]
    nBitInByte  : INT;    // 字节内起始位 [0..7]
    bCrossByte  : BOOL;   // 该项跨字节 / crosses byte
    bAligned    : BOOL;   // 字节对齐 / aligned
    bInRange    : BOOL;   // 落在 8 字节帧内 / in frame
END_VAR
VAR CONSTANT
    DL_EIGHT : INT := 8;
    DL_MAXBIT: INT := 64;
END_VAR

// 段 1｜预置
nByteOffset := 0;
nBitInByte := 0;
bCrossByte := FALSE;
bAligned := FALSE;
bInRange := FALSE;

// 段 2｜入参闸
IF (nBitsBefore < 0) OR (nItemBits <= 0) THEN
    RETURN;
END_IF;
IF (nBitsBefore + nItemBits) > DL_MAXBIT THEN
    RETURN;    // 越出经典 CAN 帧
END_IF;

// 段 3｜偏移拆分
nByteOffset := nBitsBefore / DL_EIGHT;
nBitInByte := nBitsBefore MOD DL_EIGHT;
bAligned := (nBitInByte = 0);
bCrossByte := (nBitInByte + nItemBits) > DL_EIGHT;
bInRange := TRUE;
FC_DL_CanopenPdoFrameUnpack := nByteOffset;
END_FUNCTION
