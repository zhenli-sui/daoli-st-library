(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialFrameSplit
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 从连续字节流中切出「完整帧」：以起止符定界，返回帧起点、帧长与
 *                         下一次扫描位置。解决的是串口最常见的结构性缺陷——一帧被拆到
 *                         两个扫描周期，或两帧粘在同一个缓冲里，现场表现为「偶发丢一条
 *                         数据、重启就好」。本件把「找帧」与「解帧」彻底分开。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据异步串行帧的起止符定界惯例
 *                         （STX…ETX）与滑动窗口扫描的通行做法；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : 找不到完整帧时 bFound=FALSE，nNextScan 指向「可能的帧头」或
 *                         nLen（全部消费），调用方据此移动残余字节；
 *                         无起止符（nStartChar=nEndChar 且为 0）时按定长 nFixLen 切帧。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aBuf       : ARRAY[0..511] OF BYTE ｜ 接收环形缓冲快照
// [IN   ] nLen       : INT ｜ 有效字节数
// [IN   ] nScanFrom  : INT ｜ 本次从哪个下标开始找（上次返回值）
// [IN   ] byStart    : BYTE ｜ 帧头字符，如 16#02（STX）
// [IN   ] byEnd      : BYTE ｜ 帧尾字符，如 16#03（ETX）
// [IN   ] nFixLen    : INT ｜ byStart=0 且 byEnd=0 时使用的定长帧长；否则忽略
// [OUT  ] nStart     : INT ｜ 帧起始下标（bFound=FALSE 时无效）
// [OUT  ] nFrameLen  : INT ｜ 帧长（含起止符）
// [OUT  ] bFound     : BOOL ｜ 找到完整帧
// [OUT  ] nNextScan  : INT ｜ 下次扫描起点
// [RET  ] 剩余可扫字节 : INT ｜ nLen - nNextScan
// 调用示例 / usage: nRest := FC_DL_SerialFrameSplit(aBuf := aRx, nLen := nRxCnt,
//   nScanFrom := nPos, byStart := 16#02, byEnd := 16#03, nFixLen := 0,
//   nStart => nS, nFrameLen => nFL, bFound => bF, nNextScan => nPos);
// 扫描周期 / scan:  FUNCTION 无状态（扫描位置由调用方持有），可在通信任务每周期调用多次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialFrameSplit : INT
VAR_INPUT
    aBuf      : ARRAY[0..511] OF BYTE;
    nLen      : INT;
    nScanFrom : INT;
    byStart   : BYTE;
    byEnd     : BYTE;
    nFixLen   : INT;
END_VAR
VAR_OUTPUT
    nStart    : INT;
    nFrameLen : INT;
    bFound    : BOOL;
    nNextScan : INT;
END_VAR
VAR
    i      : INT;
    nHead  : INT;
    bStop  : BOOL;
END_VAR

nStart := -1;
nFrameLen := 0;
bFound := FALSE;
FC_DL_SerialFrameSplit := 0;

IF (nLen <= 0) OR (nLen > 512) THEN
    nNextScan := nLen;
    RETURN;
END_IF;

nHead := nScanFrom;
IF nHead < 0 THEN
    nHead := 0;
END_IF;
IF nHead >= nLen THEN
    nNextScan := nLen;
    RETURN;
END_IF;

(* 定长模式：无起止符 *)
IF (byStart = 16#00) AND (byEnd = 16#00) THEN
    IF nFixLen <= 0 THEN
        nNextScan := nLen;
        RETURN;
    END_IF;
    IF (nHead + nFixLen) <= nLen THEN
        nStart := nHead;
        nFrameLen := nFixLen;
        bFound := TRUE;
        nNextScan := nHead + nFixLen;
    ELSE
        nNextScan := nHead;                        (* 不足一帧，等下一批 *)
    END_IF;
    FC_DL_SerialFrameSplit := nLen - nNextScan;
    RETURN;
END_IF;

(* 定界模式：找 byStart，再往后找 byEnd *)
bStop := FALSE;
i := nHead;
WHILE (i < nLen) AND (NOT bStop) DO
    IF aBuf[i] = byStart THEN
        nStart := i;
        bStop := TRUE;
    ELSE
        i := i + 1;
    END_IF;
END_WHILE;

IF nStart < 0 THEN
    nNextScan := nLen;                             (* 全是噪声，全部消费 *)
    RETURN;
END_IF;

bStop := FALSE;
i := nStart + 1;
WHILE (i < nLen) AND (NOT bStop) DO
    IF aBuf[i] = byEnd THEN
        nFrameLen := i - nStart + 1;
        bFound := TRUE;
        nNextScan := i + 1;
        bStop := TRUE;
    ELSE
        i := i + 1;
    END_IF;
END_WHILE;

IF NOT bFound THEN
    nStart := -1;
    nNextScan := nLen - 1;                         (* 保留可能的帧头字节 *)
    IF nNextScan < 0 THEN
        nNextScan := 0;
    END_IF;
END_IF;

FC_DL_SerialFrameSplit := nLen - nNextScan;

END_FUNCTION
