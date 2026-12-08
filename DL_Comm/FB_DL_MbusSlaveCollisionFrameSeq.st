(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MbusSlaveCollisionFrameSeq
 * 类型 (Type)           : FB（通信：M-Bus 抄表巡检与冲突帧处理）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信协议·仪表总线
 * 功能 (Function)       : 一次抄读（REQ_UD2）若总线上有两块表同地址，会收到
 *                         校验失败或异常短帧——这是"地址冲突"而非"通信故障"，
 *                         处理方式完全不同：冲突要改地址，故障要查线。本件按巡
 *                         检游标逐表请求，对失败按错误类型分流计数，连续冲突的
 *                         表号进冲突表供现场处理，正常表推进游标。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 M-Bus 主站巡检流程与
 *                         地址冲突识别惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 同一表连续 nMaxRetry 次冲突才记入冲突表，避免偶发误判。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bStart        : BOOL ｜ 启动巡检（上升沿）
// [IN ] nPrimaryAddr  : INT  ｜ 当前请求的一次地址
// [IN ] bRespOk       : BOOL ｜ 本次抄读成功（帧校验通过）
// [IN ] bCrcFail      : BOOL ｜ 校验失败（疑似冲突）
// [IN ] nMaxRetry     : INT  ｜ 冲突计数阈值（默认 3）
// [OUT] nReqAddr      : INT  ｜ 下一条请求地址
// [OUT] bScanning     : BOOL ｜ 巡检中
// [OUT] nCollisionCnt : INT  ｜ 冲突表条目数
// [OUT] arCollision   : ARRAY[1..32] OF INT ｜ 冲突地址表
// 调用示例 / usage: fbScan(bStart := bGo, nPrimaryAddr := nAddr, bRespOk := bOk, bCrcFail := bBad);
// 扫描周期 / scan:   每次抄读完成后调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MbusSlaveCollisionFrameSeq
VAR_INPUT
    bEnable     : BOOL := TRUE;
    bStart      : BOOL;
    nPrimaryAddr : INT;
    bRespOk     : BOOL;
    bCrcFail    : BOOL;
    nMaxRetry   : INT := 3;
END_VAR
VAR_OUTPUT
    nReqAddr      : INT;
    bScanning     : BOOL;
    nCollisionCnt : INT;
    arCollision   : ARRAY[1..32] OF INT;
END_VAR
VAR
    bPrevStart : BOOL;
    nFailAddr  : INT;
    nFailCnt   : INT;
    i          : INT;
    bFound     : BOOL;
END_VAR

IF (NOT bEnable) THEN
    bScanning := FALSE;
    RETURN;
END_IF

IF bStart AND (NOT bPrevStart) THEN
    bScanning := TRUE;
    nReqAddr := 1;
    nCollisionCnt := 0;
    nFailCnt := 0;
    nFailAddr := 0;
END_IF
bPrevStart := bStart;

IF NOT bScanning THEN
    RETURN;
END_IF

IF bRespOk THEN
    nFailCnt := 0;
    nReqAddr := nPrimaryAddr + 1;
    IF nReqAddr > 250 THEN
        bScanning := FALSE;                  // 一轮结束
    END_IF
ELSIF bCrcFail THEN
    IF nPrimaryAddr = nFailAddr THEN
        nFailCnt := nFailCnt + 1;
    ELSE
        nFailAddr := nPrimaryAddr;
        nFailCnt := 1;
    END_IF

    IF nFailCnt >= nMaxRetry THEN
        // 记入冲突表（去重）
        bFound := FALSE;
        FOR i := 1 TO nCollisionCnt DO
            IF arCollision[i] = nPrimaryAddr THEN
                bFound := TRUE;
            END_IF
        END_FOR
        IF (NOT bFound) AND (nCollisionCnt < 32) THEN
            nCollisionCnt := nCollisionCnt + 1;
            arCollision[nCollisionCnt] := nPrimaryAddr;
        END_IF
        nFailCnt := 0;
        nReqAddr := nPrimaryAddr + 1;        // 跳过该表继续
    ELSE
        nReqAddr := nPrimaryAddr;            // 重试同址
    END_IF
ELSE
    nReqAddr := nPrimaryAddr;                // 无应答，重试
END_IF

END_FUNCTION_BLOCK
