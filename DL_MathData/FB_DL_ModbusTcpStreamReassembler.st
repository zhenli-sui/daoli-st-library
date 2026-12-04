(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ModbusTcpStreamReassembler
 * 类型 (Type)           : FB（带接收缓冲状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·Modbus-TCP
 * 功能 (Function)       :
 *   把 TCP 字节流重组成完整 MBAP 帧：TCP 是流协议，一次 recv 可能收到半帧、
 *   也可能收到 1.5 帧或 3 帧粘在一起，按"一次 recv 一帧"处理必然丢帧。
 *   ① 帧长以 MBAP 长度字段为准（6 + LEN），不猜、不按收包边界切；
 *   ② 长度字段非法（<2 或 >254）时说明流失步，必须逐字节前移重同步，
 *      并把丢弃字节数输出——静默丢弃会让后续所有帧永久错位；
 *   ③ 缓冲满仍凑不成帧（长度字段谎报大值）时置 bOverflow 并整体复位，
 *      否则缓冲永远腾不出来，表现为"设备掉线但 TCP 连接还在"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Messaging on TCP/IP
 *                         Implementation Guide V1.0b 第 4.1 节（MBAP 与流式重组）；
 *                         TCP 流语义依 RFC 9293 第 3.7 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；固定数组，无动态内存
 * 接口约定 (Contract)   : 单次最多产出一帧；调用方须循环调用直到 bFrameReady=FALSE
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bPush     : BOOL ｜ 本拍有新数据
// [IN ] aChunk    : ARRAY[1..256] OF BYTE ｜ 本次收到的字节
// [IN ] nChunkLen : INT  ｜ 本次收到的字节数 1..256
// [IN ] bReset    : BOOL ｜ 连接重建时清缓冲与统计
// [OUT] bFrameReady : BOOL ｜ 已产出一帧
// [OUT] aFrame      : ARRAY[1..260] OF BYTE ｜ 完整帧（含 7 字节 MBAP）
// [OUT] nFrameLen   : INT  ｜ 帧长 = 6 + LEN
// [OUT] nUnitId     : INT  ｜ 该帧单元标识（便于上层分桶）
// [OUT] nDropped    : DINT ｜ 累计丢弃字节（重同步代价，用于判断链路质量）
// [OUT] nResync     : DINT ｜ 累计重同步次数
// [OUT] bOverflow   : BOOL ｜ 缓冲满仍无完整帧，本拍已复位
// 计算口径 / formula: 帧长 = 6 + (buf[5]*256 + buf[6])；合法 LEN 2..254
// 调用示例 / usage:
//   fbRx(bPush := bGot, aChunk := aRaw, nChunkLen := nGot, bReset := bReconn,
//        bFrameReady => bF, aFrame => aFrm, nFrameLen => nFl, nUnitId => nUid);
// 扫描周期 / scan:  每次 socket 可读时调用；同一拍内循环调用直到 bFrameReady=FALSE
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；缓冲 600 字节固定
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_ModbusTcpStreamReassembler
VAR_INPUT
    bPush     : BOOL;                        // 有新数据 / New data
    aChunk    : ARRAY[1..256] OF BYTE;       // 本次数据 / Chunk
    nChunkLen : INT;                         // 本次长度 / Chunk length
    bReset    : BOOL;                        // 复位 / Reset
END_VAR
VAR_OUTPUT
    bFrameReady : BOOL;                      // 产出完整帧 / Frame ready
    aFrame      : ARRAY[1..260] OF BYTE;     // 完整帧 / Complete frame
    nFrameLen   : INT;                       // 帧长 / Frame length
    nUnitId     : INT;                       // 单元标识 / Unit id
    nDropped    : DINT;                      // 累计丢弃 / Dropped bytes
    nResync     : DINT;                      // 重同步次数 / Resync count
    bOverflow   : BOOL;                      // 缓冲溢出 / Overflow
END_VAR
VAR
    aBuf    : ARRAY[1..600] OF BYTE;         // 接收缓冲 / Receive buffer
    nBufLen : INT;                           // 缓冲有效长度 / Valid length
    nNeed   : INT;                           // 本帧需要长度 / Required length
    nLenFld : INT;                           // 长度字段 / Length field
    i       : INT;                           // 循环变量 / Loop index
    k       : INT;                           // 搬移变量 / Shift index
END_VAR
VAR CONSTANT
    DL_MBAP_LEN  : INT := 6;     // MBAP 前 6 字节（不含 UID）
    DL_LEN_MIN   : INT := 2;     // 最短长度字段
    DL_LEN_MAX   : INT := 254;   // 最长长度字段
    DL_BUF_MAX   : INT := 600;   // 缓冲上限
END_VAR

bFrameReady := FALSE;
nFrameLen := 0;
nUnitId := 0;
bOverflow := FALSE;

// 段 1｜复位：连接重建必须清统计口径，否则丢字节率永远失真
IF bReset THEN
    nBufLen := 0;
    nDropped := 0;
    nResync := 0;
    FOR i := 1 TO DL_BUF_MAX DO
        aBuf[i] := 0;
    END_FOR;
    RETURN;
END_IF;

// 段 2｜追加新字节（超出缓冲的部分丢弃并计数）
IF bPush AND (nChunkLen > 0) THEN
    IF nChunkLen > 256 THEN
        nChunkLen := 256;
    END_IF;
    FOR i := 1 TO nChunkLen DO
        IF nBufLen < DL_BUF_MAX THEN
            nBufLen := nBufLen + 1;
            aBuf[nBufLen] := aChunk[i];
        ELSE
            nDropped := nDropped + 1;
        END_IF;
    END_FOR;
END_IF;

// 段 3｜重同步：长度字段非法时逐字节前移，直到剩余不足 6 字节
WHILE nBufLen >= DL_MBAP_LEN DO
    nLenFld := BYTE_TO_INT(aBuf[5]) * 256 + BYTE_TO_INT(aBuf[6]);
    IF (nLenFld < DL_LEN_MIN) OR (nLenFld > DL_LEN_MAX) THEN
        // 丢首字节，前移
        FOR k := 2 TO nBufLen DO
            aBuf[k - 1] := aBuf[k];
        END_FOR;
        nBufLen := nBufLen - 1;
        nDropped := nDropped + 1;
        nResync := nResync + 1;
    ELSE
        EXIT;
    END_IF;
END_WHILE;

// 段 4｜凑够一帧则产出，剩余字节前移；凑不够且缓冲已满则判失步并复位
IF nBufLen >= DL_MBAP_LEN THEN
    nLenFld := BYTE_TO_INT(aBuf[5]) * 256 + BYTE_TO_INT(aBuf[6]);
    nNeed := DL_MBAP_LEN + nLenFld;
    IF nNeed > DL_BUF_MAX THEN
        // 长度字段谎报大值：这是失步而不是真长帧，整段丢弃并计数
        nDropped := nDropped + INT_TO_DINT(nBufLen);
        FOR i := 1 TO DL_BUF_MAX DO
            aBuf[i] := 0;
        END_FOR;
        nBufLen := 0;
        bOverflow := TRUE;
        RETURN;
    END_IF;
    IF nBufLen >= nNeed THEN
        FOR i := 1 TO nNeed DO
            aFrame[i] := aBuf[i];
        END_FOR;
        nFrameLen := nNeed;
        nUnitId := BYTE_TO_INT(aBuf[7]);
        bFrameReady := TRUE;
        // 余下字节前移
        FOR k := nNeed + 1 TO nBufLen DO
            aBuf[k - nNeed] := aBuf[k];
        END_FOR;
        nBufLen := nBufLen - nNeed;
    ELSIF nBufLen >= DL_BUF_MAX THEN
        // 缓冲满仍等不到声明的长度：对端在谎报，整段丢弃
        nDropped := nDropped + INT_TO_DINT(nBufLen);
        FOR i := 1 TO DL_BUF_MAX DO
            aBuf[i] := 0;
        END_FOR;
        nBufLen := 0;
        bOverflow := TRUE;
    END_IF;
END_IF;

END_FUNCTION_BLOCK
