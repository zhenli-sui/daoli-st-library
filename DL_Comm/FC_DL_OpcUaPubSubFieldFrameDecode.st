(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaPubSubFieldFrameDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   OPC UA PubSub 数据集字段（DataSetField）按编码位图还原为数值。
 *   UADP 用 EncodingFlags 指明字段是否带状态码/时间戳；本件按位图逐字段推进偏移，
 *   支持 Int32 与 Float 两种最常用编码，返回字段值、是否带状态、偏移推进量。
 *   偏移推进必须精确，否则后续字段全部错位——这是 PubSub 解析最常见的现场故障。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 14 DataSetField 编码标志（bit0 状态码、bit1 时间戳、bit2 图片）与变长字段推进规则的公开描述
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 编码标志 0..7；字段类型 1=Int32/2=Float；偏移 0..1400
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nEncFlags        : INT    ｜ 编码标志位图
// [IN  ] nFieldType       : INT    ｜ 1 Int32 / 2 Float
// [IN  ] nOffset          : INT    ｜ 当前字段起始偏移
// [IN  ] nRawInt          : DINT   ｜ Int32 编码时的原值
// [IN  ] rRawReal         : REAL   ｜ Float 编码时的原值
// [OUT ] rValue           : REAL   ｜ 字段数值
// [OUT ] bHasStatus       : BOOL   ｜ 带状态码
// [OUT ] bHasTime         : BOOL   ｜ 带时间戳
// [OUT ] nAdvance         : INT    ｜ 本字段总推进字节
// [OUT ] nNextOffset      : INT    ｜ 下一字段偏移
// [OUT ] bOk              : BOOL   ｜ 解码成功
// 计算口径 / formula: advance = 4 + (4 if status) + (8 if time)；next = offset + advance
// 调用示例 / usage:
//   bOk := FC_DL_OpcUaPubSubFieldFrameDecode(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaPubSubFieldFrameDecode : BOOL
VAR_INPUT
    nEncFlags      : INT    ;  // 编码标志位图
    nFieldType     : INT    ;  // 1 Int32 / 2 Float
    nOffset        : INT    ;  // 当前字段起始偏移
    nRawInt        : DINT   ;  // Int32 编码时的原值
    rRawReal       : REAL   ;  // Float 编码时的原值

END_VAR
VAR_OUTPUT
    rValue         : REAL   ;  // 字段数值
    bHasStatus     : BOOL   ;  // 带状态码
    bHasTime       : BOOL   ;  // 带时间戳
    nAdvance       : INT    ;  // 本字段总推进字节
    nNextOffset    : INT    ;  // 下一字段偏移
    bOk            : BOOL   ;  // 解码成功

END_VAR
VAR
    nBase          : INT    ;  // 值本体字节数
END_VAR
VAR CONSTANT
    DL_UADP_FLAG_STATUS : INT    := 1            ;  // 状态码标志位
    DL_UADP_FLAG_TIME : INT    := 2            ;  // 时间戳标志位
    DL_UADP_STATUS_BYTES : INT    := 4            ;  // 状态码字节数
    DL_UADP_TIME_BYTES : INT    := 8            ;  // 时间戳字节数
    DL_UADP_VAL32_BYTES : INT    := 4            ;  // 32 位值字节数

END_VAR
    bOk := FALSE;
    rValue := 0.0;
    nAdvance := 0;
    nNextOffset := nOffset;

    // 编码标志只定义了低 3 位，高位出现说明版本不一致
    IF (nEncFlags < 0) OR (nEncFlags > 7) THEN
        RETURN;
    END_IF;
    IF nOffset < 0 THEN
        RETURN;
    END_IF;

    bHasStatus := (nEncFlags AND DL_UADP_FLAG_STATUS) <> 0;
    bHasTime := (nEncFlags AND DL_UADP_FLAG_TIME) <> 0;

    // 值本体：Int32 直接转 REAL，Float 原样取；两者都占 4 字节
    IF nFieldType = 1 THEN
        rValue := DINT_TO_REAL(nRawInt);
        nBase := DL_UADP_VAL32_BYTES;
    ELSIF nFieldType = 2 THEN
        rValue := rRawReal;
        nBase := DL_UADP_VAL32_BYTES;
    ELSE
        RETURN;   // 未支持的字段类型，宁可不解析也不猜
    END_IF;

    // 推进量必须把状态码与时间戳都算进去，否则后续字段整体错位
    nAdvance := nBase;
    IF bHasStatus THEN
        nAdvance := nAdvance + DL_UADP_STATUS_BYTES;
    END_IF;
    IF bHasTime THEN
        nAdvance := nAdvance + DL_UADP_TIME_BYTES;
    END_IF;

    nNextOffset := nOffset + nAdvance;
    bOk := TRUE;
    FC_DL_OpcUaPubSubFieldFrameDecode := bOk;
END_FUNCTION
