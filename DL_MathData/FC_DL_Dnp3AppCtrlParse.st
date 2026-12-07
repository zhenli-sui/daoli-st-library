(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dnp3AppCtrlParse
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·DNP3 帧层
 * 功能 (Function)       :
 *   DNP3 应用层控制字节解码：FIR(0x80) / FIN(0x40) / CON(0x20) / UNS(0x10) /
 *   SEQ(0x0F)。
 *   与应用层的"分段"要和传输层的分段区分：传输层管的是链路 MTU 切块，应用层管的是
 *   对象太多装不下时的分片。两层都有 SEQ，但取值域不同（应用 0..15，传输 0..63），
 *   混用会让重组永远等不到齐。
 *   CON 位表示"要求应用层确认"，与链路层确认是两回事，不可合并处理。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1815-2012 第 4.2.1 节（应用层控制字节与 SEQ 语义）、
 *                         第 4.2.4 节（应用层分片与确认）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 本件只拆位，不做分片状态维护（分片状态属应用层会话，需另外的 FB 承接）
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   nCtrl 应用层控制字节 [0..255]
// 计算口径 / formula:
//   FIR=b7 FIN=b6 CON=b5 UNS=b4 SEQ=b3..0（应用层 SEQ 只有 4 位，0..15）
//   bSolicited = NOT UNS（UNS=1 表示非请求响应）
// 调用示例 / usage:
//   bOk := FC_DL_Dnp3AppCtrlParse(nCtrl := nAppCtrl, bFir => bF, bFin => bL,
//           bCon => bC, bUns => bU, nSeq => nS, bSolicited => bSol);
// 扫描周期 / 每收一帧应用报文一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dnp3AppCtrlParse : BOOL
VAR_INPUT
    nCtrl : INT;
END_VAR
VAR_OUTPUT
    bFir       : BOOL;
    bFin       : BOOL;
    bCon       : BOOL;
    bUns       : BOOL;
    nSeq       : INT;
    bSolicited : BOOL;
    bSingleFrag: BOOL;   // FIR 且 FIN：单帧报文
    bOk        : BOOL;
END_VAR

bFir := FALSE;
bFin := FALSE;
bCon := FALSE;
bUns := FALSE;
nSeq := 0;
bSolicited := FALSE;
bSingleFrag := FALSE;
bOk := FALSE;

IF (nCtrl >= 0) AND (nCtrl <= 255) THEN
    IF (nCtrl / 128) MOD 2 = 1 THEN
        bFir := TRUE;
    END_IF;
    IF (nCtrl / 64) MOD 2 = 1 THEN
        bFin := TRUE;
    END_IF;
    IF (nCtrl / 32) MOD 2 = 1 THEN
        bCon := TRUE;
    END_IF;
    IF (nCtrl / 16) MOD 2 = 1 THEN
        bUns := TRUE;
    END_IF;
    nSeq := nCtrl MOD 16;
    bSolicited := NOT bUns;
    bSingleFrag := bFir AND bFin;
    bOk := TRUE;
END_IF;

FC_DL_Dnp3AppCtrlParse := bOk;
END_FUNCTION
