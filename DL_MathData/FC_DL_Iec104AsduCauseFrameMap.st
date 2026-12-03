(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec104AsduCauseFrameMap
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 60870-5-104
 * 功能 (Function)       : 传送原因（COT）解析与语义映射。COT 字节低 6 位为原因码、bit6 为
 *                         P/N 标志（1=否定确认）、bit7 为源发地址标志（通常 0）。否定确认
 *                         若被当成正常确认处理，会把"命令被拒绝"记成"命令已执行"，是遥控
 *                         误判的典型来源，故 P/N 必须单独取出。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60870-5-104 第 5.3 节传送原因
 *                         分配表（1~47）与 P/N 位定义；独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；BYTE 位与运算。
 * 接口约定 (Contract)   : 输入原始 COT 字节；输出原因码、P/N、是否需确认、是否异常。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nCotByte  : BYTE ｜ 原始传送原因字节
// [OUT  ] nCot      : INT  ｜ 原因码（低 6 位，1~47）
// [OUT  ] bNegative : BOOL ｜ 否定确认（bit6）
// [OUT  ] bNeedAck  : BOOL ｜ 该原因码是否需要对方确认
// [OUT  ] bAbnormal : BOOL ｜ 异常类原因（44~47 未知项）
// [OUT  ] bValid    : BOOL ｜ 原因码在标准分配表内
// [OUT  ] bBad      : BOOL ｜ 入参非法
// [RET  ] 原因码    : INT
// 计算口径 / formula: cot = byte AND 16#3F；P/N = (byte AND 16#40)<>0
// 调用示例 / usage:
//   nC := FC_DL_Iec104AsduCauseFrameMap(nCotByte := 16#47, nCot => nCode,
//   bNegative => bNeg, bNeedAck => bAck, bAbnormal => bAb, bValid => bV, bBad => bB);
// 扫描周期 / scan:  事件触发（每帧解析前调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；原因码 0 与 48~63 保留，置 bValid=FALSE
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec104AsduCauseFrameMap : INT
VAR_INPUT
    nCotByte  : BYTE;   // 传送原因字节 / Cause byte
END_VAR
VAR_OUTPUT
    nCot      : INT;    // 原因码 / Cause code
    bNegative : BOOL;   // 否定确认 / Negative confirm
    bNeedAck  : BOOL;   // 需确认 / Acknowledge required
    bAbnormal : BOOL;   // 异常原因 / Abnormal cause
    bValid    : BOOL;   // 标准内 / Standard defined
    bBad      : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    nRaw : INT;         // 原始字节值 / Raw byte value
END_VAR
VAR CONSTANT
    DL_MASK_COT : BYTE := 16#3F;   // 原因码掩码 / Cause mask
    DL_MASK_PN  : BYTE := 16#40;   // P/N 位 / P/N bit
END_VAR

FC_DL_Iec104AsduCauseFrameMap := 0;
nCot := 0;
bNegative := FALSE;
bNeedAck := FALSE;
bAbnormal := FALSE;
bValid := FALSE;
bBad := FALSE;

nRaw := BYTE_TO_INT(nCotByte);
nCot := BYTE_TO_INT(nCotByte AND DL_MASK_COT);

IF (nCotByte AND DL_MASK_PN) <> 0 THEN
    bNegative := TRUE;
END_IF;

// 需要确认的原因：激活(6)、停止激活(8)、总召唤(5/6)、时钟同步(6)
IF (nCot = 5) OR (nCot = 6) OR (nCot = 8) THEN
    bNeedAck := TRUE;
END_IF;

// 44~47 是"未知类型/原因/公共地址/信息对象地址"，属对方报文异常
IF (nCot >= 44) AND (nCot <= 47) THEN
    bAbnormal := TRUE;
END_IF;

IF (nCot >= 1) AND (nCot <= 47) THEN
    bValid := TRUE;
ELSE
    bValid := FALSE;
END_IF;

FC_DL_Iec104AsduCauseFrameMap := nCot;
END_FUNCTION
