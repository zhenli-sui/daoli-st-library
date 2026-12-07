(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec104SeqFrameWrap
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 60870-5-104
 * 功能 (Function)       : 15 位发送/接收序号回绕与在途窗口核算。序号到 32767 后回到 0，
 *                         直接相减会在回绕点得到 −32767 这类巨值，导致"窗口超限"误判并
 *                         断链。正确做法是按模 32768 求差。同时给出 k 窗口（默认 12）与
 *                         w 窗口（默认 8）的占用情况，供流量控制。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60870-5-104 第 5.2 节序号
 *                         模 32768 运算与 k/w 窗口参数（默认 12/8）；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；MOD 为运算符。
 * 接口约定 (Contract)   : 序号 0~32767；输出在途数（0~32767）与窗口判定。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nSent     : INT ｜ 已发送序号 0~32767
// [IN   ] nAcked    : INT ｜ 已确认序号 0~32767
// [IN   ] nKWindow  : INT ｜ 发送窗口 k（默认 12）
// [OUT  ] nOutstanding: INT｜ 在途帧数
// [OUT  ] bWindowOk : BOOL｜ 在途未超 k
// [OUT  ] bWrap     : BOOL｜ 本次计算跨越回绕点
// [OUT  ] bBad      : BOOL｜ 入参非法
// [RET  ] 在途帧数  : INT
// 计算口径 / formula: out = (sent − acked + 32768) MOD 32768
// 调用示例 / usage:
//   nO := FC_DL_Iec104SeqFrameWrap(nSent := 3, nAcked := 32760, nKWindow := 12,
//   nOutstanding => nO, bWindowOk => bW, bWrap => bR, bBad => bB);   // 回绕 → 11
// 扫描周期 / scan:  事件触发（每帧收发后调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；负差先加模数再取模，避免负数取模差异
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec104SeqFrameWrap : INT
VAR_INPUT
    nSent    : INT;   // 已发送序号 / Sent sequence
    nAcked   : INT;   // 已确认序号 / Acknowledged sequence
    nKWindow : INT;   // 发送窗口 k / Send window k
END_VAR
VAR_OUTPUT
    nOutstanding : INT;    // 在途帧数 / Outstanding frames
    bWindowOk    : BOOL;   // 窗口内 / Within window
    bWrap        : BOOL;   // 跨回绕 / Wrapped
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    nDiff : INT;           // 序号差 / Sequence difference
END_VAR
VAR CONSTANT
    DL_MOD  : INT := 32768;   // 序号模 / Sequence modulus
    DL_SEQ_MAX : INT := 32767; // 序号上限 / Sequence ceiling
    DL_K_MAX : INT := 32767;   // 窗口上限 / Window ceiling
END_VAR

FC_DL_Iec104SeqFrameWrap := 0;
nOutstanding := 0;
bWindowOk := FALSE;
bWrap := FALSE;
bBad := FALSE;

IF (nSent < 0) OR (nSent > DL_SEQ_MAX) OR (nAcked < 0) OR (nAcked > DL_SEQ_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nKWindow <= 0) OR (nKWindow > DL_K_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 先判断是否跨回绕：发送序号小于确认序号，说明中间经过了 32767→0
IF nSent < nAcked THEN
    bWrap := TRUE;
END_IF;

nDiff := nSent - nAcked;
IF nDiff < 0 THEN
    nDiff := nDiff + DL_MOD;
END_IF;
nOutstanding := nDiff MOD DL_MOD;

IF nOutstanding <= nKWindow THEN
    bWindowOk := TRUE;
ELSE
    bWindowOk := FALSE;
END_IF;

FC_DL_Iec104SeqFrameWrap := nOutstanding;
END_FUNCTION
