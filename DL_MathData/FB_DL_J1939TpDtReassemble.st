(*==============================================================================
 * 组件名称 (Component)  : FB_DL_J1939TpDtReassemble
 * 类型 (Type)           : FB（有状态，跨包重组）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·J1939 传输协议
 * 功能 (Function)       :
 *   TP.DT 分包重组：序号字节 1..255 + 7 字节载荷，按序写入 56 字节窗口。
 *   三重守卫：包号必须严格递增（跳包即判 seq 错并丢弃该会话）、包间超时 750 ms
 *   （J1939-21 的 T1）、窗口越界即拒写。序号重复是最常见故障——重发包若被当成
 *   新包写入，重组结果会整体错位 7 字节，且 CRC 往往还能"碰巧"通过。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SAE J1939-21 第 5.10.3 节
 *                         （TP.DT 格式、T1=750ms、会话中止条件）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；TON 为标准定时器
 * 接口约定 (Contract)   : 8 包窗口（56 字节），覆盖 DM1 多包与常见短报文；
 *                         更长报文请由上层按段清窗续收
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nSeq      : 分包序号 [1..8]
//   nD1..nD7  : 7 字节载荷，末包不足 7 字节由发送端补 0xFF
//   nExpTotal : 来自 TP.CM 的分包总数 [1..8]
//   bReset    : 清窗（新会话开始 / ABORT 后）
// 计算口径 / formula:
//   写入偏移 = (nSeq-1)*7 + k, k=1..7
// 调用示例 / usage:
//   fbDt(bReset := bNewSession, bNewPacket := bRx, nSeq := nSeq,
//        nD1 := aD[1], nD2 := aD[2], nD3 := aD[3], nD4 := aD[4],
//        nD5 := aD[5], nD6 := aD[6], nD7 := aD[7], nExpTotal := 3,
//        bComplete => bDone, nRecvPkts => nGot);
// 扫描周期 / 每次收到 TP.DT 触发一次；超时判定依赖周期调用（建议 <=50 ms）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；TO N 每拍无条件刷新
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_J1939TpDtReassemble
VAR_INPUT
    bNewPacket : BOOL;   // 本拍收到一个 TP.DT 包
    bReset     : BOOL;   // 清窗
    nSeq       : INT;    // 包号 [1..8]
    nD1 : INT;
    nD2 : INT;
    nD3 : INT;
    nD4 : INT;
    nD5 : INT;
    nD6 : INT;
    nD7 : INT;
    nExpTotal  : INT;    // 期望分包数 [1..8]
END_VAR
VAR_OUTPUT
    nRecvPkts : INT;     // 已收包数
    nBytesReady : INT;   // 已就绪字节数
    bComplete : BOOL;    // 收齐
    bSeqError : BOOL;    // 包号跳变
    bTimeout  : BOOL;    // 包间超时
END_VAR
VAR
    aBuf : ARRAY[1..56] OF DINT;   // 重组窗口
    nExpSeq : INT;                 // 下一个期望包号
    nBase : INT;
    k : INT;
    tonGap : TON;                  // 包间超时 750 ms
END_VAR

// 段 1｜定时器每拍无条件刷新
tonGap(IN := (nRecvPkts > 0) AND (NOT bComplete) AND (NOT bSeqError),
       PT := T#750MS);
bTimeout := tonGap.Q;

// 段 2｜清窗
IF bReset OR bTimeout THEN
    FOR k := 1 TO 56 DO
        aBuf[k] := 0;
    END_FOR;
    nRecvPkts := 0;
    nBytesReady := 0;
    nExpSeq := 1;
    bComplete := FALSE;
    bSeqError := FALSE;
    RETURN;
END_IF;

// 段 3｜收包
IF bNewPacket THEN
    IF (nSeq < 1) OR (nSeq > 8) OR (nExpTotal < 1) OR (nExpTotal > 8) THEN
        bSeqError := TRUE;
        RETURN;
    END_IF;
    IF nSeq <> nExpSeq THEN
        bSeqError := TRUE;   // 重发/跳包一律判错，不做"容错补齐"
        RETURN;
    END_IF;
    nBase := (nSeq - 1) * 7;
    aBuf[nBase + 1] := nD1;
    aBuf[nBase + 2] := nD2;
    aBuf[nBase + 3] := nD3;
    aBuf[nBase + 4] := nD4;
    aBuf[nBase + 5] := nD5;
    aBuf[nBase + 6] := nD6;
    aBuf[nBase + 7] := nD7;
    nRecvPkts := nRecvPkts + 1;
    nExpSeq := nSeq + 1;
    nBytesReady := nRecvPkts * 7;
    IF nRecvPkts >= nExpTotal THEN
        bComplete := TRUE;
    END_IF;
END_IF;
END_FUNCTION_BLOCK
