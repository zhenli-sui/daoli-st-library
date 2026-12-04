(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec61850GooseHeaderBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 61850 GOOSE 帧
 * 功能 (Function)       :
 *   构造 GOOSE 报文头（8 字节 APPID/Length/Reserved1/Reserved2 + goosePdu 前段
 *   gocbRef/tAL/stNum/sqNum/test/confRev/ndsCom/numDatSetEntries）。
 *   ① Length 字段从 APPID 起算（含这 8 字节头），不是从以太网帧首、也不是从 0x61；
 *     差 8 字节是对端丢弃整帧且不报原因的常见故障；② stNum 只在数据集值变化时 +1，
 *     sqNum 每帧 +1 且变化时归零 —— 这两个写反会让订阅方误判“状态抖了”。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61850-8-1:2011
 *                         第 19.2 节（GOOSE 报文格式与各字段编码）、第 19.5 节
 *                         （stNum/sqNum 的递增规则）；ISO 8825-1（INTEGER 编码）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数运算
 * 接口约定 (Contract)   : 不含 allData(A/B)；数据集条目由紧随其后的组帧工位追加
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nAppId        : 0..16383（GOOSE 保留区间 0x0000..0x3FFF）
//   aGocbRef      : 控制块引用，如 "IED1/LLN0$GO$GCB1"，1..60 字节
//   nTAL          : timeAllowedToLive，毫秒；须 ≥ 2×T0，否则订阅方频繁超时
//   nStNum        : 状态序号 0..4294967295（DINT 承载低 31 位 + 高位标志）
//   nSqNum        : 序号 0..4294967295
//   bTest/nConfRev/bNdsCom/nNumEntries : test / confRev / ndsCom / 数据集条目数
// 计算口径 / formula:
//   content = (2+gocb) + 6(tAL) + 6(stNum) + 6(sqNum) + 3(test) + 6(confRev)
//             + 3(ndsCom) + 3(numEntries) = gocb + 35
//   APDU = 2 + content；Length 字段 = 8 + APDU（从 APPID 起算）
// 调用示例 / usage:
//   bOk := FC_DL_Iec61850GooseHeaderBuild(nAppId := 16#0C01, aGocbRef := aRef,
//            nRefLen := 22, nTAL := 4000, nStNum := 7, nSqNum := 3,
//            bTest := FALSE, nConfRev := 1, bNdsCom := FALSE, nNumEntries := 12,
//            aHdr => aOut, nLen => nOutLen);
// 扫描周期 / 每帧 GOOSE 调用一次；重发间隔由 FC_DL_Iec61850GooseRetransmitSchedule 给
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// 已知边界 / limit: 32 位序号以 DINT 正区间表示 0..2147483647，超过须由上层分段
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec61850GooseHeaderBuild : BOOL
VAR_INPUT
    nAppId      : INT;
    aGocbRef    : ARRAY[1..64] OF INT;
    nRefLen     : INT;
    nTAL        : DINT;
    nStNum      : DINT;
    nSqNum      : DINT;
    bTest       : BOOL;
    nConfRev    : DINT;
    bNdsCom     : BOOL;
    nNumEntries : INT;
END_VAR
VAR_OUTPUT
    aHdr : ARRAY[1..128] OF INT;
    nLen : INT;
    nErr : INT;   // 0 正常 / 1 APPID 越界 / 2 引用长度越界 / 3 tAL 越界 / 4 序号越界 / 5 条目数越界
END_VAR
VAR
    i      : INT;
    nPos   : INT;
    nCont  : INT;
    nApdu  : INT;
    nFrm   : INT;
END_VAR

// 段 1｜预置
nErr := 0;
nLen := 0;
nPos := 0;
FOR i := 1 TO 128 DO
    aHdr[i] := 0;
END_FOR;

// 段 2｜入参守卫
IF (nAppId < 0) OR (nAppId > 16383) THEN
    nErr := 1;
    FC_DL_Iec61850GooseHeaderBuild := FALSE;
    RETURN;
END_IF;
IF (nRefLen < 1) OR (nRefLen > 60) THEN
    nErr := 2;
    FC_DL_Iec61850GooseHeaderBuild := FALSE;
    RETURN;
END_IF;
IF (nTAL < 2) OR (nTAL > 600000) THEN
    nErr := 3;
    FC_DL_Iec61850GooseHeaderBuild := FALSE;
    RETURN;
END_IF;
IF (nStNum < 0) OR (nSqNum < 0) THEN
    nErr := 4;
    FC_DL_Iec61850GooseHeaderBuild := FALSE;
    RETURN;
END_IF;
IF (nNumEntries < 1) OR (nNumEntries > 64) THEN
    nErr := 5;
    FC_DL_Iec61850GooseHeaderBuild := FALSE;
    RETURN;
END_IF;

// 段 3｜长度链
nCont := nRefLen + 35;
nApdu := 2 + nCont;
IF (nApdu > 127) OR ((8 + nApdu) > 127 + 8) THEN
    nErr := 2;   // 内容超短式上限：gocbRef 需 ≤90 字节，本件按 60 严格拒绝
    FC_DL_Iec61850GooseHeaderBuild := FALSE;
    RETURN;
END_IF;
nFrm := 8 + nApdu;

// 段 4｜8 字节固定头（APPID 大端、Length 从 APPID 起算）
nPos := 1;
aHdr[nPos] := nAppId / 256;      nPos := nPos + 1;
aHdr[nPos] := nAppId MOD 256;    nPos := nPos + 1;
aHdr[nPos] := nFrm / 256;        nPos := nPos + 1;
aHdr[nPos] := nFrm MOD 256;      nPos := nPos + 1;
aHdr[nPos] := 0;                 nPos := nPos + 1;   // Reserved1
aHdr[nPos] := 0;                 nPos := nPos + 1;
aHdr[nPos] := 0;                 nPos := nPos + 1;   // Reserved2
aHdr[nPos] := 0;                 nPos := nPos + 1;

// 段 5｜goosePdu
aHdr[nPos] := 97;   nPos := nPos + 1;   // 61 goosePdu
aHdr[nPos] := nCont; nPos := nPos + 1;
aHdr[nPos] := 128;  nPos := nPos + 1;   // 80 gocbRef
aHdr[nPos] := nRefLen; nPos := nPos + 1;
FOR i := 1 TO nRefLen DO
    aHdr[nPos] := aGocbRef[i];
    nPos := nPos + 1;
END_FOR;
aHdr[nPos] := 129; nPos := nPos + 1;    // 81 timeAllowedToLive
aHdr[nPos] := 4;   nPos := nPos + 1;
aHdr[nPos] := (nTAL / 16777216) MOD 256; nPos := nPos + 1;
aHdr[nPos] := (nTAL / 65536) MOD 256;    nPos := nPos + 1;
aHdr[nPos] := (nTAL / 256) MOD 256;      nPos := nPos + 1;
aHdr[nPos] := nTAL MOD 256;              nPos := nPos + 1;
aHdr[nPos] := 133; nPos := nPos + 1;    // 85 stNum
aHdr[nPos] := 4;   nPos := nPos + 1;
aHdr[nPos] := (nStNum / 16777216) MOD 256; nPos := nPos + 1;
aHdr[nPos] := (nStNum / 65536) MOD 256;    nPos := nPos + 1;
aHdr[nPos] := (nStNum / 256) MOD 256;      nPos := nPos + 1;
aHdr[nPos] := nStNum MOD 256;              nPos := nPos + 1;
aHdr[nPos] := 134; nPos := nPos + 1;    // 86 sqNum
aHdr[nPos] := 4;   nPos := nPos + 1;
aHdr[nPos] := (nSqNum / 16777216) MOD 256; nPos := nPos + 1;
aHdr[nPos] := (nSqNum / 65536) MOD 256;    nPos := nPos + 1;
aHdr[nPos] := (nSqNum / 256) MOD 256;      nPos := nPos + 1;
aHdr[nPos] := nSqNum MOD 256;              nPos := nPos + 1;
aHdr[nPos] := 135; nPos := nPos + 1;    // 87 test
aHdr[nPos] := 1;   nPos := nPos + 1;
IF bTest THEN
    aHdr[nPos] := 255;
ELSE
    aHdr[nPos] := 0;
END_IF;
nPos := nPos + 1;
aHdr[nPos] := 136; nPos := nPos + 1;    // 88 confRev
aHdr[nPos] := 4;   nPos := nPos + 1;
aHdr[nPos] := (nConfRev / 16777216) MOD 256; nPos := nPos + 1;
aHdr[nPos] := (nConfRev / 65536) MOD 256;    nPos := nPos + 1;
aHdr[nPos] := (nConfRev / 256) MOD 256;      nPos := nPos + 1;
aHdr[nPos] := nConfRev MOD 256;              nPos := nPos + 1;
aHdr[nPos] := 137; nPos := nPos + 1;    // 89 ndsCom
aHdr[nPos] := 1;   nPos := nPos + 1;
IF bNdsCom THEN
    aHdr[nPos] := 255;
ELSE
    aHdr[nPos] := 0;
END_IF;
nPos := nPos + 1;
aHdr[nPos] := 138; nPos := nPos + 1;    // 8A numDatSetEntries
aHdr[nPos] := 1;   nPos := nPos + 1;
aHdr[nPos] := nNumEntries; nPos := nPos + 1;

nLen := nPos - 1;
FC_DL_Iec61850GooseHeaderBuild := TRUE;
END_FUNCTION
