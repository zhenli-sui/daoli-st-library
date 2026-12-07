(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Dnp3TransportReassemble
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·DNP3 帧层
 * 功能 (Function)       :
 *   DNP3 传输层重组：应用报文被切成多段，每段首字节带 FIR/FIN/SEQ。
 *   重组的三条硬规则：① SEQ 必须逐段 +1 并对 64 取模，跳号说明丢段，整条报文
 *   必须丢弃（不能补零，补零等于伪造数据）；② 必须收到 FIR 才能开始，中途出现的
 *   FIR 是上一条的残骸，直接重开；③ 超时未收齐就作废，否则半条报文会一直占着缓冲，
 *   后面每条都拼错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1815-2012 第 4.3 节（传输层分段头 FIR/FIN/SEQ）、第 4.3.2 节
 *                         （重组规则与丢弃条件）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 单条应用报文上限 128 字节（定长缓冲）；超限置 bOverflow 并作废，不局部保留
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   bNewSeg   新分段就绪（上升沿处理；电平保持不会重复入队）
//   nSeq      分段序号 [0..63]；bFir/bFin 该段的起/止标志
//   aSeg/nSegLen 分段数据（定长 16）与有效长度
//   rNowMs    当前毫秒时基；rTimeoutMs 收齐超时 [ms]，典型 5000
//   bReset    清缓冲与统计
// 计算口径 / formula:
//   期望序号 nExp 初值 = 首个 FIR 段的 nSeq；以后每收一段 nExp=(nSeq+1) MOD 64
//   跳号/未 FIR/超时 → 作废并 nDrop+1；收满（bFin 且 nMsgLen<=128）→ bCompletePulse 一拍
// 调用示例 / usage:
//   fbR(bNewSeg := bSegRdy, nSeq := nS, bFir := bF, bFin := bL, aSeg := aS,
//       nSegLen := nL, rNowMs := rMs, rTimeoutMs := 5000.0, bReset := FALSE,
//       aMsg => aOut, nMsgLen => nOutLen, bCompletePulse => bDone,
//       nDropCount => nDrop);
// 扫描周期 / 每收一帧一次（100 ms 级），超时靠 rNowMs 比对而非定时器
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_Dnp3TransportReassemble
VAR_INPUT
    bNewSeg    : BOOL;
    nSeq       : INT;
    bFir       : BOOL;
    bFin       : BOOL;
    aSeg       : ARRAY[1..16] OF BYTE;
    nSegLen    : INT;
    rNowMs     : REAL;
    rTimeoutMs : REAL;
    bReset     : BOOL;
END_VAR
VAR_OUTPUT
    aMsg          : ARRAY[1..128] OF BYTE;
    nMsgLen       : INT;
    bCompletePulse: BOOL;
    nDropCount    : DINT;
    bOverflow     : BOOL;
    nExpSeq       : INT;
    bInProgress   : BOOL;
END_VAR
VAR
    bPrev     : BOOL;
    bActive   : BOOL;
    nExp      : INT;
    nLen      : INT;
    rLastMs   : REAL;
    nI        : INT;
    bSeqBad   : BOOL;
END_VAR

IF bReset THEN
    bActive := FALSE;
    nLen := 0;
    nExp := 0;
    nDropCount := 0;
    bOverflow := FALSE;
    bCompletePulse := FALSE;
    rLastMs := 0.0;
    bPrev := FALSE;
    FOR nI := 1 TO 128 DO
        aMsg[nI] := 0;
    END_FOR;
    nMsgLen := 0;
    nExpSeq := 0;
    bInProgress := FALSE;
ELSE
    bCompletePulse := FALSE;

    // 段 1｜超时作废：半条报文不允许长期驻留缓冲
    IF bActive AND (rTimeoutMs > 0.0) THEN
        IF (rNowMs - rLastMs) > rTimeoutMs THEN
            bActive := FALSE;
            nLen := 0;
            nDropCount := nDropCount + 1;
        END_IF;
    END_IF;

    IF bNewSeg AND (NOT bPrev) THEN
        bSeqBad := FALSE;

        IF bFir THEN
            // 段 2｜新报文起始：无论之前状态如何，一律重开
            bActive := TRUE;
            nLen := 0;
            nExp := nSeq;
            bOverflow := FALSE;
        END_IF;

        IF NOT bActive THEN
            // 段 3｜未见过 FIR 的孤儿段：丢弃，不尝试猜测
            nDropCount := nDropCount + 1;
            bSeqBad := TRUE;
        ELSIF nSeq <> nExp THEN
            // 段 4｜跳号：整条作废，绝不补零
            bActive := FALSE;
            nLen := 0;
            nDropCount := nDropCount + 1;
            bSeqBad := TRUE;
        END_IF;

        IF (NOT bSeqBad) AND (nSegLen >= 0) AND (nSegLen <= 16) THEN
            IF (nLen + nSegLen) > 128 THEN
                // 段 5｜超长：作废，不局部保留
                bOverflow := TRUE;
                bActive := FALSE;
                nLen := 0;
                nDropCount := nDropCount + 1;
            ELSE
                FOR nI := 1 TO nSegLen DO
                    aMsg[nLen + nI] := aSeg[nI];
                END_FOR;
                nLen := nLen + nSegLen;
                nExp := (nSeq + 1) MOD 64;
                rLastMs := rNowMs;

                IF bFin THEN
                    bActive := FALSE;
                    bCompletePulse := TRUE;
                END_IF;
            END_IF;
        END_IF;
    END_IF;
    bPrev := bNewSeg;
END_IF;

nMsgLen := nLen;
nExpSeq := nExp;
bInProgress := bActive;
END_FUNCTION_BLOCK
