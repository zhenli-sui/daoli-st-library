(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipIdentityAttrMap
 * 类型 (Type)           : FC（纯函数 · 表驱动）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·EtherNet/IP CIP 对象模型
 * 功能 (Function)       :
 *   Identity 对象（类 0x01，实例 1）属性表映射：属性号 → (类型码, 字节宽, 偏移)。
 *   这张表是解析 ListIdentity 应答与 Identity 显式读的公共底座：
 *     1 Vendor ID      UINT   2B  偏移 0
 *     2 Device Type    UINT   2B  偏移 2
 *     3 Product Code   UINT   2B  偏移 4
 *     4 Revision       UINT   2B  偏移 6（高字节 major、低字节 minor）
 *     5 Status         WORD   2B  偏移 8（位域，见 StatusDecode）
 *     6 Serial Number  UDINT  4B  偏移 10
 *     7 Product Name   SHORT_STRING 变长 偏移 14
 *   偏移是**服务数据起点**（不含类型码字节）时算的；调用方若拿到的是含类型码的
 *   完整应答，需先跳 1 字节，本件用 bHasTypeCode 显式表达这一点。
 *   为什么单列这张表：现场把 Revision 的高低字节读反、把 Status 当 Revision 用的
 *   组态错误极常见，且症状是"设备能连、版本号显示 3.20 实际 20.3"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》表 5-1.1
 *                         （Identity Object 属性定义）、EDS 规范第 6 章（设备标识）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL
 * 接口约定 (Contract)   : 只算偏移与宽度，不读缓冲；变长属性（7 Product Name）返回
 *                         偏移与上限宽度 34，实际长度由首字节给出。
 * 轮次 (Round)          : AUTHOR-R143 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nAttr       : INT ｜ Identity 属性号 1..7（其他=未定义）
// [IN ] bHasTypeCode: BOOL｜ 服务数据是否含类型码首字节（TRUE 时偏移+1）
// [OUT] nTypeCode   : INT ｜ CIP 类型码（0xC1 BOOL / 0xC2 SINT / 0xC3 INT / 0xC4 DINT /
//                         0xC6 REAL / 0xC7 UINT / 0xC8 UDINT / 0xD0 STRING）
// [OUT] nWidth      : INT ｜ 字节宽（变长属性给上限）
// [OUT] nOffset     : INT ｜ 相对服务数据起点的偏移
// [OUT] bVarLen     : BOOL｜ 变长属性
// [OUT] bValid      : BOOL｜ 属性号已定义
// [RET] 偏移        : INT（未定义属性返回 -1）
// 计算口径 / formula: 固定偏移累计 2+2+2+2+2+4 = 14，属性 7 起于 14
// 调用示例 / usage:
//   nO := FC_DL_EnipCipIdentityAttrMap(nAttr := 6, bHasTypeCode := TRUE,
//           nTypeCode => nT, nWidth => nW, nOffset => nO, bVarLen => bVL, bValid => bV);
//   // 属性 6（序列号）→ 0xC8 UDINT、4 字节、偏移 11（14 + 1 类型码）
// 扫描周期 / scan:  解析 Identity 应答时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipIdentityAttrMap : INT
VAR_INPUT
    nAttr        : INT;
    bHasTypeCode : BOOL;
END_VAR
VAR_OUTPUT
    nTypeCode : INT;
    nWidth    : INT;
    nOffset   : INT;
    bVarLen   : BOOL;
    bValid    : BOOL;
END_VAR
VAR
    nBase : INT;
    nOff  : INT;
END_VAR

nTypeCode := 0; nWidth := 0; bVarLen := FALSE; bValid := FALSE;

// 段 1｜类型码字节是否计入
nBase := 0;
IF bHasTypeCode THEN
    nBase := 1;
END_IF;

// 段 2｜按属性号给出类型、宽度与固定偏移
CASE nAttr OF
    1:                                  // Vendor ID
        nTypeCode := 16#C7; nWidth := 2; nOff := 0;
    2:                                  // Device Type
        nTypeCode := 16#C7; nWidth := 2; nOff := 2;
    3:                                  // Product Code
        nTypeCode := 16#C7; nWidth := 2; nOff := 4;
    4:                                  // Revision（高字节 major）
        nTypeCode := 16#C7; nWidth := 2; nOff := 6;
    5:                                  // Status（位域）
        nTypeCode := 16#C7; nWidth := 2; nOff := 8;
    6:                                  // Serial Number
        nTypeCode := 16#C8; nWidth := 4; nOff := 10;
    7:                                  // Product Name（SHORT_STRING，1 长字节 + ≤33 字符）
        nTypeCode := 16#D0; nWidth := 34; nOff := 14; bVarLen := TRUE;
    ELSE
        nTypeCode := 0; nWidth := 0; nOff := -1;
END_CASE;

IF nOff < 0 THEN
    nOffset := -1;
    FC_DL_EnipCipIdentityAttrMap := -1;
    RETURN;
END_IF;

bValid := TRUE;
nOffset := nOff + nBase;

FC_DL_EnipCipIdentityAttrMap := nOffset;
END_FUNCTION
