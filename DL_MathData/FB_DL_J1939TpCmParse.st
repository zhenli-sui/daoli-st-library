(*==============================================================================
 * 组件名称 (Component)  : FB_DL_J1939TpCmParse
 * 类型 (Type)           : FB（无状态解析，仅做一致性判定）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·J1939 传输协议
 * 功能 (Function)       :
 *   解析 TP.CM（PGN 0xEC00）连接管理报文：RTS/CTS/EOM_ACK/BAM/ABORT 五种控制字节，
 *   取出整包字节数、分包总数、下一个期望包号与被传输的 PGN。分包总数不采信报文
 *   里的字段，而用 ceil(size/7) 重算并比对——报文里的总数写错是常见实现缺陷，
 *   采信它会让重组端少收一包还判「完成」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SAE J1939-21 第 5.10 节
 *                         传输协议（TP.CM 控制字节、BAM 与 RTS/CTS 会话）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : 帧长恒 8 字节；不足 8 字节由上层补 0xFF 后再调用
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nCtrl : 16=RTS 17=CTS 19=EOM_ACK 32=BAM 255=ABORT
//   nMsgSize : 整包字节数，有效 9..1785（BAM/ RTS 必带）
//   nPktTotal: 报文声明分包数；本组件同时给出重算值供比对
// 计算口径 / formula:
//   pkt = (size + 6) / 7   // 整数除法即向上取整
// 调用示例 / usage:
//   fbTpCm(bNewFrame := bRx, nB0 := aD[1], nB1 := aD[2], nB2 := aD[3],
//          nB3 := aD[4], nB4 := aD[5], nB5 := aD[6], nB6 := aD[7], nB7 := aD[8],
//          bValid => bOk, nTpPgn => nPgn, nMsgSize => nSize);
// 扫描周期 / 每收到一帧 TP.CM 调用一次（1 次/帧，非周期任务）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_J1939TpCmParse
VAR_INPUT
    bNewFrame : BOOL;   // 本拍收到一帧 TP.CM
    nB0 : INT;          // 控制字节
    nB1 : INT;          // 整包大小 低字节
    nB2 : INT;          // 整包大小 高字节
    nB3 : INT;          // 声明分包总数
    nB4 : INT;          // 下一个期望包号（CTS/EOM_ACK）
    nB5 : INT;          // 被传输 PGN 低字节
    nB6 : INT;          // 被传输 PGN 中字节
    nB7 : INT;          // 被传输 PGN 高字节
END_VAR
VAR_OUTPUT
    bValid    : BOOL;   // 控制字节合法且字段自洽
    bRts      : BOOL;
    bCts      : BOOL;
    bEomAck   : BOOL;
    bBam      : BOOL;
    bAbort    : BOOL;
    nMsgSize  : INT;    // 整包字节数 [9..1785]
    nPktTotal : INT;    // 声明分包数
    nPktCalc  : INT;    // 重算分包数
    nPktNext  : INT;    // 下一个期望包号 [1..255]
    nTpPgn    : DINT;   // 被传输 PGN
    bCountOk  : BOOL;   // 声明值 == 重算值
END_VAR
VAR
    aB : ARRAY[1..8] OF INT;
    i  : INT;
    nSum : INT;
END_VAR

// 段 1｜预置
bValid := FALSE;
bRts := FALSE;
bCts := FALSE;
bEomAck := FALSE;
bBam := FALSE;
bAbort := FALSE;
nMsgSize := 0;
nPktTotal := 0;
nPktCalc := 0;
nPktNext := 0;
nTpPgn := 0;
bCountOk := FALSE;

// 段 2｜字节范围守卫（总线异常会给出 >255 的脏值）
aB[1] := nB0;
aB[2] := nB1;
aB[3] := nB2;
aB[4] := nB3;
aB[5] := nB4;
aB[6] := nB5;
aB[7] := nB6;
aB[8] := nB7;
FOR i := 1 TO 8 DO
    IF (aB[i] < 0) OR (aB[i] > 255) THEN
        RETURN;
    END_IF;
END_FOR;

// 段 3｜控制字节分类
CASE aB[1] OF
    16:  bRts := TRUE;
    17:  bCts := TRUE;
    19:  bEomAck := TRUE;
    32:  bBam := TRUE;
    255: bAbort := TRUE;
ELSE
    RETURN;
END_CASE;

// 段 4｜字段装配（小端）
nMsgSize := aB[2] + aB[3] * 256;
nPktTotal := aB[4];
nPktNext := aB[5];
nTpPgn := aB[6] + aB[7] * 256 + aB[8] * 65536;

// 段 5｜一致性
IF (nMsgSize < 9) OR (nMsgSize > 1785) THEN
    RETURN;
END_IF;
nPktCalc := (nMsgSize + 6) / 7;
IF nPktCalc <> nPktTotal THEN
    bCountOk := FALSE;
    // 字节数合法但总数不符：仍交付解析结果，由上层决定是否拒收
    bValid := bRts OR bBam;
    RETURN;
END_IF;
bCountOk := TRUE;

IF bCts OR bEomAck THEN
    IF (nPktNext < 1) OR (nPktNext > nPktCalc) THEN
        RETURN;
    END_IF;
END_IF;
bValid := TRUE;
END_FUNCTION_BLOCK
