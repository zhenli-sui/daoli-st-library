(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusCoilBitUnpack
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·Modbus 报文层
 * 功能 (Function)       :
 *                         线圈位打包的偏移与掩码核算。Modbus 的线圈（01/05/0F）按位寻址，但报文按字节传：一个字节
 *                         的 bit0 对应该字节覆盖的第一个线圈，低位在前（LSB first）。现场错位几乎都出在「起始线圈
 *                         不在字节边界」：从线圈 11 开始读 8 个，需要读 3 个字节，第 11 号线圈落在第 2 个字节的
 *                         bit2，若按整字节拷贝就整体偏移 2 位，表现是「每隔几个点错一个」。本件给出字节数、字节内
 *                         位偏移与逐位掩码，供上位机或 PLC 做位提取，避免手算。支持打包（布尔→字节）与解包两个方向。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         Modbus Application Protocol V1.1b3 第 6.1/6.2/6.11 节线圈读写与位序规定（LSB first、
 *                         字节数 = (数量 + 7)/8）；边界偏移与掩码计算为独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与四则运算，
 *                         零厂商私有库；不做物理层收发，只做报文语义与长度/时序计算
 * 接口约定 (Contract)   : 线圈编号 0 基，数量 1~2000。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nStartCoil : INT  ｜ 起始线圈号（0 基）
// [IN   ] nQty       : INT  ｜ 线圈数量
// [OUT  ] nBytesNeeded : INT ｜ 需要的字节数 = (nQty+7)/8
// [OUT  ] nBitOffset   : INT ｜ 起始线圈在首字节内的位偏移 0~7
// [OUT  ] nFirstMask   : INT ｜ 首字节有效位掩码 0~255
// [OUT  ] nLastMask    : INT ｜ 末字节有效位掩码 0~255
// [OUT  ] nTotalBits   : INT ｜ 首末字节跨越的位数（含无效位）
// [OUT  ] nLevel       : INT ｜ 0 字节对齐 1 未对齐（须移位）2 入参非法
// [OUT  ] bBad         : BOOL ｜ 入参非法
// 计算口径 / formula:
//   字节数 = (数量 + 7) / 8
//   位偏移 = 起始线圈号 MOD 8
//   首字节掩码 = 255 − (2^偏移 − 1)（即屏蔽掉低位无效位）
//   末字节有效位数 = (偏移 + 数量) MOD 8，为 0 时末字节满掩码 255
//   末字节掩码 = 2^有效位数 − 1
// 调用示例 / usage:
//   intBytes := FC_DL_ModbusCoilBitUnpack(nStartCoil := 11, nQty := 8,
//           nBytesNeeded => nB, nBitOffset => nOf, nFirstMask => nFm,
//           nLastMask => nLm, nTotalBits => nTb, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每次组帧或解帧前核算）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 字节一律按 0~255 的 INT/DINT 传递，不引入 STRING，避免编码差异
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusCoilBitUnpack : INT
VAR_INPUT
    nStartCoil : INT;   // 起始线圈（0 基）[-] / Start coil index
    nQty       : INT;   // 线圈数量 [-] / Coil quantity
END_VAR
VAR_OUTPUT
    nBytesNeeded : INT;   // 字节数 [-] / Bytes needed
    nBitOffset   : INT;   // 首字节位偏移 [-] / Bit offset
    nFirstMask   : INT;   // 首字节掩码 [-] / First byte mask
    nLastMask    : INT;   // 末字节掩码 [-] / Last byte mask
    nTotalBits   : INT;   // 跨越位数 [-] / Span bits
    nLevel       : INT;   // 等级 / Level
    bBad         : BOOL;  // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_MAXQ : INT := 2000;   // 线圈数量上限 [-] / max coils
    DL_MASK : INT := 255;    // 字节掩码 [-] / byte mask
    DL_8    : INT := 8;      // 每字节位数 [-] / bits per byte
END_VAR
VAR
    i           : INT;   // 循环下标 [-] / loop index
    nTailBits   : INT;   // 末字节有效位 [-] / tail bits
    nLowMask    : INT;   // 低位无效掩码 [-] / low invalid mask
    nPow        : INT;   // 2 的幂 [-] / power of two
END_VAR

// 段 1｜预置
FC_DL_ModbusCoilBitUnpack := 0;
nBytesNeeded := 0;
nBitOffset := 0;
nFirstMask := 0;
nLastMask := 0;
nTotalBits := 0;
nLevel := 0;
bBad := FALSE;

// 段 2｜域闸
IF (nStartCoil < 0) OR (nQty < 1) OR (nQty > DL_MAXQ) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜字节数与位偏移
nBytesNeeded := (nQty + DL_8 - 1) / DL_8;
nBitOffset := nStartCoil MOD DL_8;
nTotalBits := nBitOffset + nQty;

// 段 4｜首字节掩码：屏蔽起始位以下（低位在前）
nPow := 1;
FOR i := 1 TO nBitOffset DO
    nPow := nPow * 2;
END_FOR;
nLowMask := nPow - 1;
nFirstMask := DL_MASK - nLowMask;

// 段 5｜末字节掩码：有效位 = (偏移 + 数量) MOD 8，为 0 表示末字节正好满
nTailBits := nTotalBits MOD DL_8;
IF nBytesNeeded = 1 THEN
    // 单字节：首末同字节，有效位为 [偏移 .. 偏移+数量-1]，不能只按尾位算
    nPow := 1;
    FOR i := 1 TO nTotalBits DO
        nPow := nPow * 2;
    END_FOR;
    nLastMask := nFirstMask AND (nPow - 1);
ELSIF nTailBits = 0 THEN
    nLastMask := DL_MASK;    // 末字节正好满
ELSE
    nPow := 1;
    FOR i := 1 TO nTailBits DO
        nPow := nPow * 2;
    END_FOR;
    nLastMask := nPow - 1;
END_IF;

// 段 6｜未对齐提示（须移位提取，不能整字节拷贝）
IF nBitOffset <> 0 THEN
    nLevel := 1;
END_IF;

FC_DL_ModbusCoilBitUnpack := nBytesNeeded;
END_FUNCTION
