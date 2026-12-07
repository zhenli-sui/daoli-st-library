(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaVariantMaskFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式
 * 功能 (Function)       : 解 Variant 的编码字节（EncodingByte）。低 6 位是内建类型号
 *                         （1 Boolean … 25 DiagnosticInfo），bit7 表示数组，bit6 表示
 *                         带维度说明。三个坑：① 类型号 0 是 Null，表示"没有值"，
 *                         不是 Boolean FALSE；② 置了 bit6 却没置 bit7 是非法组合，
 *                         对端一律回 BadDecodingError，本地若能提前拦掉就能报出
 *                         组包方的错而不是链路错；③ 类型号 26..63 保留，遇到必须
 *                         拒绝而不是当未知类型透传。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 6（1.05）§5.2.2.16
 *                         Variant 编码与 §5.1.2 内建类型表独立实现；未复制任何源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : bInvalid 覆盖"保留类型号"与"维度位无数组位"两类非法；
 *                         bNull 仅在类型号 0 时置位，与 bInvalid 互斥。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bMask        : BYTE｜ Variant EncodingByte
// [OUT  ] nBuiltinType : INT ｜ 内建类型号 0..25
// [OUT  ] bIsArray    : BOOL｜ bit7 数组
// [OUT  ] bHasDims    : BOOL｜ bit6 带维度
// [OUT  ] bNull       : BOOL｜ 类型号 0（Null，无值）
// [OUT  ] bInvalid    : BOOL｜ 保留类型号或维度/数组位组合非法
// [OUT  ] bScalarFixed: BOOL｜ 定长标量（Boolean/SByte/Byte/Int16/UInt16/Int32/
//                         UInt32/Int64/UInt64/Float/Double 之一），可不看长度直接取
// [RET  ] 类型号      : INT
// 计算口径 / formula: type = bMask AND 16#3F；array = (bMask AND 16#80) <> 0；
//                     dims = (bMask AND 16#40) <> 0
// 调用示例 / usage: n := FC_DL_OpcUaVariantMaskFrameDecode(bMask := 16#8B,
//   nBuiltinType => nType, bIsArray => bArr, bHasDims => bDim, bNull => bNul,
//   bInvalid => bInv, bScalarFixed => bFix);
// 扫描周期 / scan:  FUNCTION 无状态；解析 Variant 前调用
// 运行环境 / env:   IEC 61131-3 标准 ST；仅位运算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaVariantMaskFrameDecode : INT
VAR_INPUT
    bMask : BYTE;
END_VAR
VAR_OUTPUT
    nBuiltinType : INT;
    bIsArray     : BOOL;
    bHasDims     : BOOL;
    bNull        : BOOL;
    bInvalid     : BOOL;
    bScalarFixed : BOOL;
END_VAR

nBuiltinType := BYTE_TO_INT(bMask AND 16#3F);
bIsArray := (bMask AND 16#80) <> 0;
bHasDims := (bMask AND 16#40) <> 0;
bNull := (nBuiltinType = 0);
bInvalid := (nBuiltinType > 25) OR (bHasDims AND NOT bIsArray);
bScalarFixed := (nBuiltinType = 1) OR ((nBuiltinType >= 2) AND (nBuiltinType <= 6))
                OR ((nBuiltinType >= 8) AND (nBuiltinType <= 13));

FC_DL_OpcUaVariantMaskFrameDecode := nBuiltinType;
END_FUNCTION
