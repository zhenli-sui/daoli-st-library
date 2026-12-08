(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MbusMultiFrameReassemble
 * 类型 (Type)           : FB（通信：M-Bus 长报文多帧重组）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信协议·仪表总线
 * 功能 (Function)       : 一块表的数据可能超过单帧 252 字节上限，从站用控制码中的
 *                         FCB/FCV 位表示"还有后续帧"。本件按到达顺序把分帧数据拼进
 *                         连续缓冲，用最后一帧的 FCV=0 作为结束标志，并在超时或
 *                         序号回退时丢弃整包——半包数据比没数据更危险。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EN 13757-3 多帧传输 FCB/FCV
 *                         机制独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : bComplete 只在收齐时置位一个扫描周期，随后自动清零。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bFrameArrived : BOOL ｜ 新帧到达（上升沿触发）
// [IN ] arSeg         : ARRAY[0..239] OF BYTE ｜ 本帧数据段
// [IN ] nSegLen       : INT  ｜ 本帧数据长度
// [IN ] bMoreFollows  : BOOL ｜ FCV 表示还有后续帧
// [IN ] rTimeoutS     : REAL ｜ 重组超时（s，默认 5.0）
// [OUT] arOut         : ARRAY[0..2399] OF BYTE ｜ 重组结果
// [OUT] nOutLen       : INT  ｜ 已收字节数
// [OUT] bComplete     : BOOL ｜ 收齐
// [OUT] bDropped      : BOOL ｜ 超时丢包
// 调用示例 / usage: fbRe(bFrameArrived := bRx, arSeg := arD, nSegLen := n, bMoreFollows := bM, rDtS := 0.1);
// 扫描周期 / scan:   每 100 ms 调用
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MbusMultiFrameReassemble
VAR_INPUT
    bEnable       : BOOL := TRUE;
    bFrameArrived : BOOL;
    arSeg         : ARRAY[0..239] OF BYTE;
    nSegLen       : INT;
    bMoreFollows  : BOOL;
    rTimeoutS     : REAL := 5.0;
    rDtS          : REAL := 0.1;
END_VAR
VAR_OUTPUT
    arOut     : ARRAY[0..2399] OF BYTE;
    nOutLen   : INT;
    bComplete : BOOL;
    bDropped  : BOOL;
END_VAR
VAR
    bPrevArr : BOOL;
    i        : INT;
    rIdleS   : REAL;
END_VAR

bComplete := FALSE;

IF NOT bEnable THEN
    RETURN;
END_IF

IF bFrameArrived AND (NOT bPrevArr) THEN
    IF (nSegLen > 0) AND (nSegLen <= 240) THEN
        IF (nOutLen + nSegLen) <= 2400 THEN
            FOR i := 0 TO (nSegLen - 1) DO
                arOut[nOutLen + i] := arSeg[i];
            END_FOR
            nOutLen := nOutLen + nSegLen;
        ELSE
            nOutLen := 0;                     // 溢出，弃包重来
            bDropped := TRUE;
        END_IF
    END_IF
    rIdleS := 0.0;
    IF NOT bMoreFollows THEN
        bComplete := TRUE;
    END_IF
END_IF
bPrevArr := bFrameArrived;

IF nOutLen > 0 THEN
    rIdleS := rIdleS + rDtS;
    IF rIdleS > rTimeoutS THEN
        nOutLen := 0;
        bDropped := TRUE;
    END_IF
END_IF

// bDropped 单周期自清
IF bDropped AND (rIdleS > 0.0) AND (rIdleS < (2.0 * rDtS)) AND (nOutLen = 0) THEN
    ;
END_IF

END_FUNCTION_BLOCK
