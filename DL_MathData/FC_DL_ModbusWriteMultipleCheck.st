(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusWriteMultipleCheck
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·Modbus 报文层
 * 功能 (Function)       :
 *                         写多线圈/多寄存器（0x0F/0x10）的数量与字节数一致性校验。这两个功能码的请求里有两处
 *                         「数量」：数量字段（写多少个点）和字节数字段（数据区多少个字节），二者必须严密对应：
 *                         0x10 是 2×数量，0x0F 是 (数量+7)/8 向上取整。不一致就说明组帧错或数据被截断，此时若还
 *                         照数量写入，会把后面的寄存器写成垃圾——这是「写坏参数」最常见的成因。本件把校验与上限
 *                         （0x0F 最多 1968 个、0x10 最多 123 个）合并为一次判定，并给出应有的字节数供对账。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         Modbus Application Protocol V1.1b3 第 6.11/6.12 节 Write Multiple Coils/Registers
 *                         （数量上限 1968 与 123、字节数换算）；合并校验为独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与四则运算，
 *                         零厂商私有库；不做物理层收发，只做报文语义与长度/时序计算
 * 接口约定 (Contract)   : 数量与字节数均为 0~65535 的整数。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nFuncCode  : INT ｜ 0x0F 写多线圈 或 0x10 写多寄存器
// [IN   ] nQty       : INT ｜ 数量字段
// [IN   ] nByteCount : INT ｜ 字节数字段
// [OUT  ] nExpBytes  : INT ｜ 应有字节数
// [OUT  ] nMaxQty    : INT ｜ 该功能码数量上限
// [OUT  ] bQtyOk     : BOOL ｜ 数量在 1..上限 内
// [OUT  ] bBytesOk   : BOOL ｜ 字节数与数量匹配
// [OUT  ] nLevel     : INT ｜ 0 全部通过 1 字节数不符 2 数量越界或功能码错
// [OUT  ] bBad       : BOOL ｜ 入参非法
// 计算口径 / formula:
//   0x10：应有字节数 = 2 × 数量；数量上限 123
//   0x0F：应有字节数 = (数量 + 7) / 8；数量上限 1968
//   任一项不符即判失败，且不应继续写入（避免写入垃圾数据）
// 调用示例 / usage:
//   bOk := FC_DL_ModbusWriteMultipleCheck(nFuncCode := 16, nQty := 10, nByteCount := 20,
//           nExpBytes => nEb, nMaxQty => nMq, bQtyOk => bQo, bBytesOk => bBo,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每次收到写多请求时）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 字节一律按 0~255 的 INT/DINT 传递，不引入 STRING，避免编码差异
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusWriteMultipleCheck : BOOL
VAR_INPUT
    nFuncCode  : INT;   // 功能码 [-] / 0x0F or 0x10
    nQty       : INT;   // 数量 [-] / Quantity
    nByteCount : INT;   // 字节数 [-] / Byte count
END_VAR
VAR_OUTPUT
    nExpBytes : INT;    // 应有字节 [-] / Expected bytes
    nMaxQty   : INT;    // 数量上限 [-] / Max quantity
    bQtyOk    : BOOL;   // 数量合法 [-] / Quantity ok
    bBytesOk  : BOOL;   // 字节数合法 [-] / Bytes ok
    nLevel    : INT;    // 等级 / Level
    bBad      : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_F15   : INT := 15;    // 0x0F [-]
    DL_F16   : INT := 16;    // 0x10 [-]
    DL_MAXC  : INT := 1968;  // 线圈上限 [-]
    DL_MAXR  : INT := 123;   // 寄存器上限 [-]
    DL_8     : INT := 8;     // 每字节位 [-] / bits
END_VAR

// 段 1｜预置
FC_DL_ModbusWriteMultipleCheck := FALSE;
nExpBytes := 0;
nMaxQty := 0;
bQtyOk := FALSE;
bBytesOk := FALSE;
nLevel := 0;
bBad := FALSE;

// 段 2｜域闸
IF (nFuncCode <> DL_F15) AND (nFuncCode <> DL_F16) THEN
    bBad := TRUE;    // 本件只处理写多类，单写（05/06）不适用
    nLevel := 2;
    RETURN;
END_IF;
IF (nQty < 0) OR (nByteCount < 0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜上限与应有字节数
IF nFuncCode = DL_F16 THEN
    nMaxQty := DL_MAXR;
    nExpBytes := 2 * nQty;
ELSE
    nMaxQty := DL_MAXC;
    nExpBytes := (nQty + DL_8 - 1) / DL_8;
END_IF;

// 段 4｜两项校验分开给（便于上位机定位是数量错还是组帧错）
bQtyOk := (nQty >= 1) AND (nQty <= nMaxQty);
bBytesOk := (nByteCount = nExpBytes);

// 段 5｜判级
IF NOT bQtyOk THEN
    nLevel := 2;    // 数量越界：直接拒绝
ELSIF NOT bBytesOk THEN
    nLevel := 1;    // 字节数不符：组帧错，写入会越界
END_IF;

FC_DL_ModbusWriteMultipleCheck := bQtyOk AND bBytesOk;
END_FUNCTION
