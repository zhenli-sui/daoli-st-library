(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec61850SvAsduHeaderBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 61850 采样值 SV
 * 功能 (Function)       :
 *   构造采样值报文的 ASDU 头（APPID/Length/Reserved + savPdu(60) + noASDU(80)
 *   + seqASDU(A2) + ASDU(30)：svID/smpCnt/confRev/smpSynch），并在同一件里完成
 *   采样计数回绕：smpCnt 按**每秒样本数**取模，不是按每周期样本数。
 *   80 点/周波 × 50 Hz = 4000 点/秒，取模 80 会让每周期归零一次、对端拼接必错位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61850-9-2:2011 第 8.6 节
 *                         （svPdu / ASDU 结构）与 UCA International 9-2LE 实施指南
 *                         第 4.2 节（80 点/周波、smpCnt 归零规则、smpSynch 语义）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数运算
 * 接口约定 (Contract)   : 只出 ASDU 头，数据通道（A2 内的 Data）由采样工位追加
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nAppId      : 0..16383，SV 常用 0x4000 起
//   aSvId       : 采样值标识，如 "MU01"，1..40 字节
//   nPrevCnt    : 上一帧 smpCnt（首帧传 -1 表示无前值）
//   nPerCycle   : 每周波采样点数，9-2LE 固定 80
//   nLineFreq   : 工频 50 或 60 Hz
//   nConfRev    : 配置版本
//   nSmpSynch   : 0=不同步 1=本地下游同步 2=全局（GPS/IEEE1588）
// 计算口径 / formula:
//   样本率 = nPerCycle × nLineFreq；smpCnt = (nPrevCnt+1) MOD 样本率
//   Length 字段 = 8 + APDU（从 APPID 起算，与 GOOSE 同口径）
// 调用示例 / usage:
//   bOk := FC_DL_Iec61850SvAsduHeaderBuild(nAppId := 16#4001, aSvId := aId,
//            nSvIdLen := 4, nPrevCnt := 3999, nPerCycle := 80, nLineFreq := 50,
//            nConfRev := 1, nSmpSynch := 2, aHdr => aOut, nLen => nOutLen,
//            nSmpCnt => nCnt);
// 扫描周期 / 每个采样中断 / 采样任务周期调用一次，必须与采样节拍同源
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec61850SvAsduHeaderBuild : BOOL
VAR_INPUT
    nAppId    : INT;
    aSvId     : ARRAY[1..48] OF INT;
    nSvIdLen  : INT;
    nPrevCnt  : DINT;
    nPerCycle : INT;
    nLineFreq : INT;
    nConfRev  : DINT;
    nSmpSynch : INT;
END_VAR
VAR_OUTPUT
    aHdr    : ARRAY[1..128] OF INT;
    nLen    : INT;
    nSmpCnt : DINT;
    nErr    : INT;   // 0 正常 / 1 APPID 越界 / 2 svID 长度越界 / 3 采样率非法 / 4 confRev 越界 / 5 smpSynch 越界
END_VAR
VAR
    i        : INT;
    nPos     : INT;
    nRate    : DINT;
    nAsdu    : INT;
    nSeq     : INT;
    nApdu    : INT;
    nFrm     : INT;
    nSvCont  : INT;
END_VAR

// 段 1｜预置
nErr := 0;
nLen := 0;
nPos := 0;
nSmpCnt := 0;
FOR i := 1 TO 128 DO
    aHdr[i] := 0;
END_FOR;

// 段 2｜入参守卫
IF (nAppId < 0) OR (nAppId > 16383) THEN
    nErr := 1;
    FC_DL_Iec61850SvAsduHeaderBuild := FALSE;
    RETURN;
END_IF;
IF (nSvIdLen < 1) OR (nSvIdLen > 40) THEN
    nErr := 2;
    FC_DL_Iec61850SvAsduHeaderBuild := FALSE;
    RETURN;
END_IF;
IF (nPerCycle < 1) OR (nPerCycle > 512) OR ((nLineFreq <> 50) AND (nLineFreq <> 60)) THEN
    nErr := 3;
    FC_DL_Iec61850SvAsduHeaderBuild := FALSE;
    RETURN;
END_IF;
IF (nConfRev < 0) OR (nConfRev > 2147483647) THEN
    nErr := 4;
    FC_DL_Iec61850SvAsduHeaderBuild := FALSE;
    RETURN;
END_IF;
IF (nSmpSynch < 0) OR (nSmpSynch > 2) THEN
    nErr := 5;
    FC_DL_Iec61850SvAsduHeaderBuild := FALSE;
    RETURN;
END_IF;

// 段 3｜采样计数回绕（按每秒样本数）
nRate := nPerCycle * nLineFreq;
IF nPrevCnt < 0 THEN
    nSmpCnt := 0;                       // 首帧从 0 起
ELSE
    nSmpCnt := (nPrevCnt + 1) MOD nRate;
END_IF;

// 段 4｜长度链（svID 段 + 82 2B + 83 4B + 85 1B）
nSvCont := (2 + nSvIdLen) + 4 + 6 + 3;
nAsdu := 2 + nSvCont;      // 30 ASDU
nSeq := 2 + nAsdu;         // A2 seqASDU
nApdu := 2 + 3 + nSeq;     // 60 savPdu + 80 noASDU(3 字节)
IF nApdu > 127 THEN
    nErr := 2;
    FC_DL_Iec61850SvAsduHeaderBuild := FALSE;
    RETURN;
END_IF;
nFrm := 8 + nApdu;

// 段 5｜固定 8 字节头
nPos := 1;
aHdr[nPos] := nAppId / 256;   nPos := nPos + 1;
aHdr[nPos] := nAppId MOD 256; nPos := nPos + 1;
aHdr[nPos] := nFrm / 256;     nPos := nPos + 1;
aHdr[nPos] := nFrm MOD 256;   nPos := nPos + 1;
aHdr[nPos] := 0; nPos := nPos + 1;
aHdr[nPos] := 0; nPos := nPos + 1;
aHdr[nPos] := 0; nPos := nPos + 1;
aHdr[nPos] := 0; nPos := nPos + 1;

// 段 6｜savPdu → noASDU → seqASDU → ASDU
aHdr[nPos] := 96;   nPos := nPos + 1;   // 60 savPdu
aHdr[nPos] := nApdu - 2; nPos := nPos + 1;
aHdr[nPos] := 128;  nPos := nPos + 1;   // 80 noASDU
aHdr[nPos] := 1;    nPos := nPos + 1;
aHdr[nPos] := 1;    nPos := nPos + 1;
aHdr[nPos] := 162;  nPos := nPos + 1;   // A2 seqASDU
aHdr[nPos] := nSeq - 2; nPos := nPos + 1;
aHdr[nPos] := 48;   nPos := nPos + 1;   // 30 ASDU
aHdr[nPos] := nAsdu - 2; nPos := nPos + 1;
aHdr[nPos] := 128;  nPos := nPos + 1;   // 80 svID
aHdr[nPos] := nSvIdLen; nPos := nPos + 1;
FOR i := 1 TO nSvIdLen DO
    aHdr[nPos] := aSvId[i];
    nPos := nPos + 1;
END_FOR;
aHdr[nPos] := 130; nPos := nPos + 1;    // 82 smpCnt（2 字节，<=4000 足够）
aHdr[nPos] := 2;   nPos := nPos + 1;
aHdr[nPos] := nSmpCnt / 256; nPos := nPos + 1;
aHdr[nPos] := nSmpCnt MOD 256; nPos := nPos + 1;
aHdr[nPos] := 131; nPos := nPos + 1;    // 83 confRev（4 字节）
aHdr[nPos] := 4;   nPos := nPos + 1;
aHdr[nPos] := (nConfRev / 16777216) MOD 256; nPos := nPos + 1;
aHdr[nPos] := (nConfRev / 65536) MOD 256;    nPos := nPos + 1;
aHdr[nPos] := (nConfRev / 256) MOD 256;      nPos := nPos + 1;
aHdr[nPos] := nConfRev MOD 256;              nPos := nPos + 1;
aHdr[nPos] := 133; nPos := nPos + 1;    // 85 smpSynch
aHdr[nPos] := 1;   nPos := nPos + 1;
aHdr[nPos] := nSmpSynch; nPos := nPos + 1;

nLen := nPos - 1;
FC_DL_Iec61850SvAsduHeaderBuild := TRUE;
END_FUNCTION
