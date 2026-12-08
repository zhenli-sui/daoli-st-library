(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Mqtt5PropertyFrameParse
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   MQTT 5.0 属性块（Properties）的变长解析：属性长度 + 逐属性 ID/值。
 *   5.0 与 3.1.1 的最大差异就是属性块，解析错一处后续全部错位。
 *   本件解析属性长度（变长整数）、首个属性 ID 及其定长值，并给出剩余字节数，
 *   供上层循环调用直到剩余为 0——单次只解一个属性，避免大循环占扫描周期。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC/MQTT 5.0 规范第 2.2.2 节属性长度变长编码与属性标识符表公开描述
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 缓冲区偏移 0..65535；属性 ID 1..255；剩余字节 0..65535
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nBufOffset       : INT    ｜ 属性块起始偏移
// [IN  ] nRemainBefore    : INT    ｜ 解析前剩余字节
// [IN  ] nPropId          : INT    ｜ 本属性标识符
// [IN  ] nPropLen         : INT    ｜ 本属性值长度（变长整数已解出）
// [OUT ] nPropValueBytes  : INT    ｜ 属性值字节数
// [OUT ] nRemainAfter     : INT    ｜ 解析后剩余字节
// [OUT ] bLastProp        : BOOL   ｜ 已是最后一个属性
// [OUT ] bOk              : BOOL   ｜ 解析成功
// 计算口径 / formula: consumed = 1 + varint_bytes(prop_len) + prop_len；remain_after = remain_before - consumed
// 调用示例 / usage:
//   bOk := FC_DL_Mqtt5PropertyFrameParse(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Mqtt5PropertyFrameParse : BOOL
VAR_INPUT
    nBufOffset     : INT    ;  // 属性块起始偏移
    nRemainBefore  : INT    ;  // 解析前剩余字节
    nPropId        : INT    ;  // 本属性标识符
    nPropLen       : INT    ;  // 本属性值长度（变长整数已解出）

END_VAR
VAR_OUTPUT
    nPropValueBytes : INT    ;  // 属性值字节数
    nRemainAfter   : INT    ;  // 解析后剩余字节
    bLastProp      : BOOL   ;  // 已是最后一个属性
    bOk            : BOOL   ;  // 解析成功

END_VAR
VAR
    nConsumed      : INT    ;  // 本属性消耗字节
END_VAR
VAR CONSTANT
    DL_MQTT5_ID_MIN : INT    := 1            ;  // 最小属性 ID
    DL_MQTT5_ID_MAX : INT    := 255          ;  // 最大属性 ID
    DL_MQTT5_VARINT_MAX : INT    := 4            ;  // 变长整数最大字节数

END_VAR
    bOk := FALSE;
    nRemainAfter := nRemainBefore;
    bLastProp := FALSE;

    // 属性 ID 为单字节，0 与 >255 都是非法
    IF (nPropId < DL_MQTT5_ID_MIN) OR (nPropId > DL_MQTT5_ID_MAX) THEN
        RETURN;
    END_IF;
    IF (nRemainBefore <= 0) OR (nBufOffset < 0) THEN
        RETURN;
    END_IF;

    // 属性值长度本身是变长整数：<=127 占 1 字节，之后每 128 进一字节
    IF nPropLen < 128 THEN
        nConsumed := 1;
    ELSIF nPropLen < 16384 THEN
        nConsumed := 2;
    ELSIF nPropLen < 2097152 THEN
        nConsumed := 3;
    ELSE
        nConsumed := DL_MQTT5_VARINT_MAX;
    END_IF;

    // 总消耗 = 属性 ID 字节 + 长度字段字节 + 值字节
    nConsumed := nConsumed + 1 + nPropLen;
    nPropValueBytes := nPropLen;

    // 剩余不足说明属性块被截断，判失败让上层整包丢弃而不是半解
    IF nConsumed > nRemainBefore THEN
        nRemainAfter := 0;
        RETURN;
    END_IF;

    nRemainAfter := nRemainBefore - nConsumed;
    bLastProp := (nRemainAfter = 0);

    bOk := TRUE;
    FC_DL_Mqtt5PropertyFrameParse := bOk;
END_FUNCTION
