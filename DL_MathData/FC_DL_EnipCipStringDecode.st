(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipStringDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   解析 CIP 字符串：CIP 的 STRING 类数据是「长度前缀 + 字符字节」，前缀宽度有两种：
 *   SHORT_STRING 用 1 字节、STRING 用 2 字节（小端）。本件按前缀取长度并把字符
 *   原样搬到目标缓冲，**不做任何字符集转换**。
 *   ① 长度前缀是"字符数"不是"总字节数"——把前缀当总长来算 consumed，会让游标
 *      少走 n 字节，后续字段整体错位（这是 CIP 报文解析最常见的错）；
 *   ② 声明长度大于可用字节 → 判 bTrunc（截断），只搬可用部分并**不改写声明长度**，
 *      让上位能看到"设备说要 40 字节、实际只给 12 字节"这个事实；
 *   ③ 声明长度大于目标缓冲 → 判 bOverflow 并拒搬，绝不截断后返回"成功"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 3-3.3 节
 *                         （STRING / SHORT_STRING 数据表示与长度前缀宽度）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT
 * 接口约定 (Contract)   : 字符按 ISO/IEC 8859-1 单字节存放；多字节字符集须上层转码
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] abySrc    : ARRAY[0..511] OF BYTE ｜ 源数据（整条服务数据或 PDU 片段）
// [IN ] nSrcLen   : INT ｜ 源有效长度
// [IN ] nOffset   : INT ｜ 字符串起始偏移（指向前缀首字节）
// [IN ] nLenBytes : INT ｜ 前缀宽度 1=SHORT_STRING，2=STRING
// [IN_OUT] abyDst : ARRAY[0..63] OF BYTE ｜ 目标字符缓冲（不含前缀）
// [IN ] nDstCap   : INT ｜ 目标缓冲可用容量
// [OUT] nStrLen   : INT ｜ 声明字符数
// [OUT] nConsumed : INT ｜ 本字符串占用字节数（前缀 + 字符，未补位）
// [OUT] bTrunc    : BOOL ｜ 声明长度超过源可用字节
// [OUT] bOverflow : BOOL ｜ 声明长度超过目标容量
// [OUT] bBad      : BOOL ｜ 前缀宽度非法 / 偏移越界
// [RET] 成功      : BOOL（bTrunc/bOverflow 为真时返回 FALSE）
// 计算口径 / formula: nStrLen = 前缀（LE）；nConsumed = nLenBytes + nStrLen
// 调用示例 / usage:
//   // 偏移 6 处一个 SHORT_STRING："ABC" → 03 41 42 43
//   bOk := FC_DL_EnipCipStringDecode(abySrc := aPdu, nSrcLen := nL, nOffset := 6,
//            nLenBytes := 1, abyDst := aName, nDstCap := 64,
//            nStrLen => nSL, nConsumed => nC, bTrunc => bT, bOverflow => bO, bBad => bB);
//   // → nSL=3、nC=4、abyDst[0..2]=41 42 43
// 扫描周期 / scan:  每解析一个字符串调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipStringDecode : BOOL
VAR_INPUT
    abySrc    : ARRAY[0..511] OF BYTE;
    nSrcLen   : INT;
    nOffset   : INT;
    nLenBytes : INT;
    nDstCap   : INT;
END_VAR
VAR_IN_OUT
    abyDst    : ARRAY[0..63] OF BYTE;
END_VAR
VAR_OUTPUT
    nStrLen   : INT;
    nConsumed : INT;
    bTrunc    : BOOL;
    bOverflow : BOOL;
    bBad      : BOOL;
END_VAR
VAR
    i         : INT;
    nAvail    : INT;
    nCopy     : INT;
    nHi       : INT;
END_VAR
VAR CONSTANT
    DL_DST_MAX : INT := 64;
    DL_SRC_MAX : INT := 512;
END_VAR

FC_DL_EnipCipStringDecode := FALSE;
nStrLen := 0; nConsumed := 0; bTrunc := FALSE; bOverflow := FALSE; bBad := FALSE;
FOR i := 0 TO DL_DST_MAX - 1 DO
    abyDst[i] := 0;
END_FOR;

// 段 1｜入参校验
IF (nLenBytes <> 1) AND (nLenBytes <> 2) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nOffset < 0) OR (nOffset + nLenBytes > nSrcLen) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nDstCap < 0) OR (nDstCap > DL_DST_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜取长度前缀（小端，宽度按 nLenBytes）
nStrLen := abySrc[nOffset];
IF nLenBytes = 2 THEN
    nHi := abySrc[nOffset + 1];
    nStrLen := nStrLen + nHi * 256;
END_IF;

nConsumed := nLenBytes + nStrLen;

// 段 3｜可用字节 = 源有效长度 - 前缀之后的起点
nAvail := nSrcLen - (nOffset + nLenBytes);
IF nAvail < 0 THEN
    nAvail := 0;
END_IF;

// 段 4｜声明长度超出源：截断搬运，保留声明值不改
IF nStrLen > nAvail THEN
    bTrunc := TRUE;
    nCopy := nAvail;
ELSE
    nCopy := nStrLen;
END_IF;

// 段 5｜声明长度超出目标容量：拒搬（截断后返回成功是最坏的结果）
IF nStrLen > nDstCap THEN
    bOverflow := TRUE;
    RETURN;
END_IF;

// 段 6｜搬运字符（源缓冲上限保护，防御调用方传入超长 nSrcLen）
IF nCopy > DL_SRC_MAX - (nOffset + nLenBytes) THEN
    nCopy := DL_SRC_MAX - (nOffset + nLenBytes);
END_IF;
FOR i := 0 TO nCopy - 1 DO
    abyDst[i] := abySrc[nOffset + nLenBytes + i];
END_FOR;

IF bTrunc OR bOverflow THEN
    FC_DL_EnipCipStringDecode := FALSE;
ELSE
    FC_DL_EnipCipStringDecode := TRUE;
END_IF;
END_FUNCTION
