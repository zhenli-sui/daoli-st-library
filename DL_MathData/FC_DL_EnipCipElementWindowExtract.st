(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipCipElementWindowExtract
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   从 CIP 数组类属性应答里按「元素窗口」取一段：给定起始元素下标、元素宽
 *   与元素个数，算出字节区间并把该区间原样搬出，供上层按元素宽逐元素解析。
 *   ① 下标 → 字节偏移必须是 **下标 × 元素宽**，不能按"字符/字节"混算；元素宽
 *      为 2 时按下标直接取字节会让第 2 个元素读到第 1 个元素的高字节；
 *   ② 上下界要显式判两头：下界 nOffset<0、上界 越界 都要拒，只判一头会读出
 *      缓冲区外的旧值（不崩、但数错，比崩溃更难查）；
 *   ③ 搬出长度取"请求元素数×元素宽"与"剩余可用"的较小值，并在 bShort 里如实
 *      报告少拿了几个元素——少拿不是错，静默少拿才是错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《CIP Vol 1》第 3-5.5.2 节
 *                         （数组属性应答：元素个数 + 元素数据）、第 3-3.3 节（元素宽）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT
 * 接口约定 (Contract)   : abySrc 容量 512；abyDst 容量 128；nElemSize ∈ {1,2,4,8}
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] abySrc    : ARRAY[0..511] OF BYTE ｜ 源服务数据（元素数据区起点为 0）
// [IN ] nSrcLen   : INT ｜ 源有效字节数
// [IN ] nIndex    : INT ｜ 起始元素下标（0 基）
// [IN ] nElemSize : INT ｜ 元素字节数 1/2/4/8
// [IN ] nCount    : INT ｜ 请求元素个数（≥1）
// [IN_OUT] abyDst : ARRAY[0..127] OF BYTE ｜ 搬出的元素字节
// [OUT] nGotBytes : INT ｜ 实际搬出字节数
// [OUT] nGotCount : INT ｜ 实际搬出元素个数（可能小于请求）
// [OUT] bShort    : BOOL ｜ 源数据不足请求元素数
// [OUT] bBad      : BOOL ｜ 入参非法 / 起始越界 / 目标溢出
// [RET] 成功      : BOOL（bShort 为真时仍返回 TRUE，但 nGotCount 已如实减少）
// 计算口径 / formula: nStart = nIndex*nElemSize；nWant = nCount*nElemSize
// 调用示例 / usage:
//   // 从下标 3 取 2 个 DINT：起始字节 12、要 8 字节
//   bOk := FC_DL_EnipCipElementWindowExtract(abySrc := aData, nSrcLen := 40,
//            nIndex := 3, nElemSize := 4, nCount := 2, abyDst := aOut,
//            nGotBytes => nGB, nGotCount => nGC, bShort => bS, bBad => bB);
// 扫描周期 / scan:  每次解析数组应答调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipCipElementWindowExtract : BOOL
VAR_INPUT
    abySrc    : ARRAY[0..511] OF BYTE;
    nSrcLen   : INT;
    nIndex    : INT;
    nElemSize : INT;
    nCount    : INT;
END_VAR
VAR_IN_OUT
    abyDst    : ARRAY[0..127] OF BYTE;
END_VAR
VAR_OUTPUT
    nGotBytes : INT;
    nGotCount : INT;
    bShort    : BOOL;
    bBad      : BOOL;
END_VAR
VAR
    i         : INT;
    nStart    : INT;
    nWant     : INT;
    nAvail    : INT;
    nCopy     : INT;
    bSizeOk   : BOOL;
END_VAR
VAR CONSTANT
    DL_SRC_MAX : INT := 512;
    DL_DST_MAX : INT := 128;
END_VAR

FC_DL_EnipCipElementWindowExtract := FALSE;
nGotBytes := 0; nGotCount := 0; bShort := FALSE; bBad := FALSE;
FOR i := 0 TO DL_DST_MAX - 1 DO
    abyDst[i] := 0;
END_FOR;

// 段 1｜入参校验
bSizeOk := (nElemSize = 1) OR (nElemSize = 2) OR (nElemSize = 4) OR (nElemSize = 8);
IF NOT bSizeOk THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nIndex < 0) OR (nCount < 1) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nSrcLen < 0) OR (nSrcLen > DL_SRC_MAX) THEN
    bBad := TRUE; RETURN;
END_IF;
IF (nElemSize * nCount) > DL_DST_MAX THEN
    bBad := TRUE; RETURN;          // 目标装不下，直接拒，不截断冒充成功
END_IF;

// 段 2｜下标 → 字节偏移（必须乘元素宽）
nStart := nIndex * nElemSize;
IF nStart >= nSrcLen THEN
    bBad := TRUE; RETURN;          // 起始已越界：不是"少拿"，是调用方算错
END_IF;

// 段 3｜请求字节数与实际可用
nWant := nCount * nElemSize;
nAvail := nSrcLen - nStart;
IF nWant > nAvail THEN
    nCopy := nAvail;
    bShort := TRUE;
ELSE
    nCopy := nWant;
END_IF;

// 段 4｜搬运
FOR i := 0 TO nCopy - 1 DO
    abyDst[i] := abySrc[nStart + i];
END_FOR;

nGotBytes := nCopy;
IF nCopy >= nElemSize THEN
    nGotCount := nCopy / nElemSize;   // 整元素计数；尾部不足一个元素的部分不计
ELSE
    nGotCount := 0;
END_IF;

FC_DL_EnipCipElementWindowExtract := TRUE;
END_FUNCTION
