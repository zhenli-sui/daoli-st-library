(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaDataValueFrameMaskDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式
 * 功能 (Function)       : 解 DataValue 的编码掩码并给出定长/变长段估算。掩码 bit0
 *                         值、bit1 状态码、bit2 源时间戳、bit3 服务端时间戳、bit4
 *                         源皮秒、bit5 服务端皮秒。三个坑：① 没有值（bit0=0）不
 *                         等于"值为 0"，很多客户端直接显示 0 造成假数据；② 皮秒
 *                         段只有 16 位且在没有对应时间戳时非法；③ 时间戳缺席时
 *                         读到的"上次值"必须整帧丢弃，不能沿用上一帧时间。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 6（1.05）§5.2.2.17
 *                         DataValue 编码掩码与 Part 4 §7.11 语义独立实现；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : nFixedBytes 只统计状态码(4)+时间戳(8/个)，值段长度因类型
 *                         而异故不计，值存在时置 bValueInlineUnknown；bPicoIllegal
 *                         表示皮秒段缺对应时间戳。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bMask         : BYTE｜ DataValue EncodingMask
// [OUT  ] bHasValue     : BOOL｜ bit0
// [OUT  ] bHasStatus    : BOOL｜ bit1
// [OUT  ] bHasSourceTs  : BOOL｜ bit2
// [OUT  ] bHasServerTs  : BOOL｜ bit3
// [OUT  ] bHasSourcePico: BOOL｜ bit4
// [OUT  ] bHasServerPico: BOOL｜ bit5
// [OUT  ] nFixedBytes   : INT ｜ 状态码 + 时间戳的固定字节数
// [OUT  ] bPicoIllegal : BOOL｜ 皮秒段缺时间戳（非法组合）
// [OUT  ] bEmpty        : BOOL｜ 只有掩码，什么都不带
// [RET  ] 固定字节数    : INT
// 计算口径 / formula: fixed = 4*(status) + 8*(sourceTs + serverTs)
// 调用示例 / usage: n := FC_DL_OpcUaDataValueFrameMaskDecode(bMask := 16#0D, bHasValue => bV,
//   bHasStatus => bS, bHasSourceTs => bST, bHasServerTs => bVT, bHasSourcePico => bSP,
//   bHasServerPico => bVP, nFixedBytes => nFx, bPicoIllegal => bPic, bEmpty => bEmp);
// 扫描周期 / scan:  FUNCTION 无状态；每次读响应解析前调用
// 运行环境 / env:   IEC 61131-3 标准 ST；仅位运算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaDataValueFrameMaskDecode : INT
VAR_INPUT
    bMask : BYTE;
END_VAR
VAR_OUTPUT
    bHasValue      : BOOL;
    bHasStatus     : BOOL;
    bHasSourceTs   : BOOL;
    bHasServerTs   : BOOL;
    bHasSourcePico : BOOL;
    bHasServerPico : BOOL;
    nFixedBytes    : INT;
    bPicoIllegal   : BOOL;
    bEmpty         : BOOL;
END_VAR
VAR
    n : INT;
END_VAR

bHasValue := (bMask AND 16#01) <> 0;
bHasStatus := (bMask AND 16#02) <> 0;
bHasSourceTs := (bMask AND 16#04) <> 0;
bHasServerTs := (bMask AND 16#08) <> 0;
bHasSourcePico := (bMask AND 16#10) <> 0;
bHasServerPico := (bMask AND 16#20) <> 0;

n := 0;
IF bHasStatus THEN
    n := n + 4;
END_IF;
IF bHasSourceTs THEN
    n := n + 8;
END_IF;
IF bHasServerTs THEN
    n := n + 8;
END_IF;
nFixedBytes := n;

bPicoIllegal := (bHasSourcePico AND NOT bHasSourceTs) OR (bHasServerPico AND NOT bHasServerTs);
bEmpty := (bMask AND 16#3F) = 0;

FC_DL_OpcUaDataValueFrameMaskDecode := n;
END_FUNCTION
