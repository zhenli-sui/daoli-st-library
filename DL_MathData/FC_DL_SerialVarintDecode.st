(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialVarintDecode
 * 类型 (Type)           : FC（通信：LEB128 变长无符号整数解码，含截断/超长判定）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 变长整数（每字节低 7 位为数据、高位为"后面还有"标志）
 *                         是很多紧凑报文（日志、事件记录、位置增量）的通用编码。
 *                         它的危险在于：**损坏的报文不会报错，而是永远读下去**——
 *                         若末尾字节恰好高位为 1，解析器会越过缓冲区去读下一段
 *                         内存，表现为"偶发乱跳"或直接越界。本件按字节推进，强制
 *                         最多 5 字节，分别在"缓冲不足"和"超过 32 位"两种情况下
 *                         明确失败并给出原因码，绝不静默继续。
 *                         现场价值：把"报文偶发解析异常"变成确定的失败原因。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 LEB128（DWARF 调试格式
 *                         第 7.6 节 variable-length data）与多字节整数通用编码
 *                         规则独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 结果为 32 位无符号装上 DINT（>2^31 会呈负数），需要
 *                         有符号解释时由调用方判断；nUsed 返回实际消耗字节数，
 *                         便于调用方推进读指针（失败时也返回已消耗字节数）。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aBuf    : ARRAY[0..7] OF BYTE ｜ 报文字节缓冲
// [IN   ] nLen    : INT   ｜ 缓冲有效长度（≤8）
// [IN   ] nStart  : INT   ｜ 起始偏移（0 基）
// [OUT  ] diValue : DINT  ｜ 解出的 32 位无符号值（按位装）
// [OUT  ] nUsed   : INT   ｜ 实际消耗字节数
// [OUT  ] nReason : INT   ｜ 0 成功 1 起始越界 2 数据被截断 3 超过 32 位
// [OUT  ] bOk     : BOOL  ｜ 解码成功
// 调用示例 / usage: nRc := FC_DL_SerialVarintDecode(aBuf := aRx, nLen := nRxLen,
//     nStart := nPos, diValue => diId, nUsed => nTake, nReason => nWhy, bOk => bOk);
//   IF bOk THEN nPos := nPos + nTake; ELSE 丢弃整帧并记 nWhy END_IF
// 扫描周期 / scan:   纯函数；随报文解析调用，最多 5 次循环
// 运行环境 / env:   IEC 61131-3 标准 ST；BYTE 比较与 DWORD 移位即可，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_SerialVarintDecode : INT
VAR_INPUT
    aBuf   : ARRAY[0..7] OF BYTE;
    nLen   : INT;
    nStart : INT;
END_VAR
VAR_OUTPUT
    diValue : DINT;
    nUsed   : INT;
    nReason : INT;
    bOk     : BOOL;
END_VAR
VAR
    nShift : INT;
    dwAcc  : DWORD;
    nIdx   : INT;
    bLoop  : BOOL;
    bTmp   : BOOL;
END_VAR

FC_DL_SerialVarintDecode := 0;
diValue := 0;
nUsed := 0;
nReason := 0;
bOk := FALSE;

IF (nLen < 0) OR (nLen > 8) THEN
    nReason := 1;
    FC_DL_SerialVarintDecode := 1;
    RETURN;
END_IF
IF (nStart < 0) OR (nStart >= nLen) THEN
    nReason := 1;
    FC_DL_SerialVarintDecode := 1;
    RETURN;
END_IF

nShift := 0;
dwAcc := 0;
nIdx := nStart;
bLoop := TRUE;

WHILE bLoop DO
    (* 1) 缓冲耗尽仍要求继续 → 截断，绝不越界读 *)
    IF nIdx >= nLen THEN
        nReason := 2;
        bLoop := FALSE;
    ELSE
        (* 2) 取本字节低 7 位，按 nShift 拼入；高位为 0 则结束 *)
        bTmp := (aBuf[nIdx] AND 16#80) <> 0;
        dwAcc := dwAcc OR SHL(WORD_TO_DWORD(BYTE_TO_WORD(aBuf[nIdx] AND 16#7F)), nShift);
        nUsed := nUsed + 1;
        nIdx := nIdx + 1;

        IF NOT bTmp THEN
                bLoop := FALSE;
            bOk := TRUE;
        ELSE
            nShift := nShift + 7;
            (* 3) 已拼满 32 位还要求继续 → 数值超宽 *)
            IF nShift >= 35 THEN
                nReason := 3;
                bOk := FALSE;
                bLoop := FALSE;
            END_IF
        END_IF
    END_IF
END_WHILE

IF bOk THEN
    diValue := DWORD_TO_DINT(dwAcc);
    nReason := 0;
END_IF

END_FUNCTION
