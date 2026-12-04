(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusTcpPduLengthCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·Modbus-TCP
 * 功能 (Function)       :
 *   按功能码核对 PDU 长度，并对读类响应做「字节计数自洽」校验。
 *   ① 不同功能码的最短 PDU 长度不同（读类请求恒 5 字节：fc+addr2+qty2；
 *      写单个请求恒 5；写多个请求 6+qty*2；读响应 2+bytecount）；
 *      用统一门限（如"至少 5 字节"）会放过截断的写多响应；
 *   ② 读响应（fc 1..4）第 2 字节是字节计数，必须等于 PDU 长度减 2，
 *      且 fc 3/4 时该计数必须是偶数——奇数说明对端少发了半个寄存器；
 *   ③ 本件只判长度，不判地址合法性；越界写保护属从站职责，不在协议层做。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 6 章（功能码定义）与各功能码
 *                         请求/响应 PDU 结构（6.1~6.11）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : nFunc 为 1..127；异常响应（fc 高位为 1）不走本件
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nFunc       : INT  ｜ 功能码 1..127（不含异常位）
// [IN ] nPduLen     : INT  ｜ 实收/待发 PDU 字节数
// [IN ] bIsResponse : BOOL ｜ TRUE=响应 PDU，FALSE=请求 PDU
// [IN ] nByteCntFld : INT  ｜ 读响应第 2 字节的实际值（请求方向忽略，填 0）
// [OUT] nMinLen     : INT  ｜ 该功能码在该方向的最短长度（0 表示未知功能码）
// [OUT] bFuncKnown  : BOOL ｜ 是否标准功能码
// [OUT] bLenOk      : BOOL ｜ nPduLen >= nMinLen
// [OUT] nByteCount  : INT  ｜ 由 PDU 长度推算的应有字节计数（非读响应为 0）
// [OUT] bByteCntOk  : BOOL ｜ 实收字节计数 == 应有值，且 fc3/4 时为偶数
// [OUT] bBad        : BOOL ｜ 入参越界
// 计算口径 / formula: 应有 BC = PDU 长度 - 2；fc3/4 要求 BC 为偶
// 调用示例 / usage:
//   bOk := FC_DL_ModbusTcpPduLengthCheck(nFunc := 3, nPduLen := 9, bIsResponse := TRUE,
//            nByteCntFld := 6, nMinLen => nMin, bFuncKnown => bK, bLenOk => bL,
//            nByteCount => nBc, bByteCntOk => bC, bBad => bB);
// 扫描周期 / scan:  每帧一次（发前核对、收后核对各一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusTcpPduLengthCheck : BOOL
VAR_INPUT
    nFunc       : INT;    // 功能码 / Function code
    nPduLen     : INT;    // PDU 长度 / PDU length
    bIsResponse : BOOL;   // 方向 / Direction
    nByteCntFld : INT;    // 实收字节计数 / Received byte count field
END_VAR
VAR_OUTPUT
    nMinLen    : INT;     // 最短长度 / Minimum length
    bFuncKnown : BOOL;    // 标准功能码 / Standard function
    bLenOk     : BOOL;    // 长度达标 / Length ok
    nByteCount : INT;     // 字节计数 / Byte count
    bByteCntOk : BOOL;    // 计数自洽 / Byte count consistent
    bBad       : BOOL;    // 入参非法 / Bad input
END_VAR
VAR
    bReadResp : BOOL;     // 是否读类响应 / Is read response
END_VAR
VAR CONSTANT
    DL_FC_READ_MIN : INT := 5;    // fc1..6 请求长度
    DL_FC_WRITE_MUL : INT := 6;   // fc15/16 请求最短（不含数据）
END_VAR

FC_DL_ModbusTcpPduLengthCheck := FALSE;
nMinLen := 0; bFuncKnown := FALSE; bLenOk := FALSE;
nByteCount := 0; bByteCntOk := TRUE; bBad := FALSE;
bReadResp := FALSE;

// 段 1｜入参校验：功能码 1..127，异常响应不走本件
IF (nFunc < 1) OR (nFunc > 127) OR (nPduLen < 1) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜按功能码与方向定最短长度
CASE nFunc OF
1, 2, 3, 4, 5, 6:
    bFuncKnown := TRUE;
    IF bIsResponse THEN
        nMinLen := 3;            // fc + bytecount + 至少 1 数据字节
        bReadResp := TRUE;
    ELSE
        nMinLen := DL_FC_READ_MIN;
    END_IF;

15, 16:
    bFuncKnown := TRUE;
    IF bIsResponse THEN
        nMinLen := 5;            // fc + addr2 + qty2（回显）
    ELSE
        nMinLen := DL_FC_WRITE_MUL;
    END_IF;

22, 23, 24:
    bFuncKnown := TRUE;
    IF bIsResponse THEN
        nMinLen := 6;            // fc + ref2 + and2 + or2
    ELSE
        nMinLen := 6;
    END_IF;

7, 11, 12, 17, 20, 21, 43:
    bFuncKnown := TRUE;
    nMinLen := 1;                // 仅功能码，无固定附加字段

ELSE
    bFuncKnown := FALSE;
    nMinLen := 1;                // 未知功能码只要求非空，交由上层判支持性
END_CASE;

// 段 3｜长度达标判定
bLenOk := (nPduLen >= nMinLen);

// 段 4｜读响应字节计数自洽：实收计数必须等于 PDU 长度减 2，
//        fc3/4 还必须是偶数（奇数意味着少发了半个寄存器）
IF bReadResp AND (nPduLen >= 3) THEN
    nByteCount := nPduLen - 2;                 // 应有值
    bByteCntOk := (nByteCntFld = nByteCount);  // 实收 vs 应有，非自证
    IF (nFunc = 3) OR (nFunc = 4) THEN
        bByteCntOk := bByteCntOk AND ((nByteCntFld MOD 2) = 0);
    END_IF;
ELSE
    nByteCount := 0;
    bByteCntOk := TRUE;
END_IF;

FC_DL_ModbusTcpPduLengthCheck := TRUE;
END_FUNCTION
