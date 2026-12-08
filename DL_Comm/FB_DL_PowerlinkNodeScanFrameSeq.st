(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PowerlinkNodeScanFrameSeq
 * 类型 (Type)           : FB（通信：POWERLINK 节点识别帧扫描）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信协议·实时以太网
 * 功能 (Function)       : 上电时管理节点要逐节点发 IdentRequest 并收 IdentResponse，
 *                         确认实际在位节点是否与配置一致。本件按游标推进扫描，
 *                         对超时节点记"缺失"、对收到响应但节点号不匹配的记"错位"
 *                         ——错位往往意味着拨码开关被改过，比缺失更难查。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EPSG DS 301 节点识别
 *                         交互流程独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 单节点超时 rTimeoutMs 后推进游标，不阻塞整轮扫描。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bStart      : BOOL ｜ 启动扫描
// [IN ] bRespArrived: BOOL ｜ 收到识别响应
// [IN ] nRespNode   : INT  ｜ 响应中的节点号
// [IN ] nExpectMax  : INT  ｜ 配置的最大节点号
// [IN ] rTimeoutMs  : REAL ｜ 单节点超时（ms，默认 200.0）
// [OUT] nScanNode   : INT  ｜ 当前扫描节点
// [OUT] nMissing    : INT  ｜ 缺失节点数
// [OUT] nMismatch   : INT  ｜ 错位节点数
// [OUT] bDone       : BOOL ｜ 扫描完成
// 调用示例 / usage: fbScan(bStart := bGo, bRespArrived := bR, nRespNode := nN, nExpectMax := 32, rDtMs := 5.0);
// 扫描周期 / scan:   每 5 ms 调用
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PowerlinkNodeScanFrameSeq
VAR_INPUT
    bEnable       : BOOL := TRUE;
    bStart        : BOOL;
    bRespArrived  : BOOL;
    nRespNode     : INT;
    nExpectMax    : INT := 32;
    rTimeoutMs    : REAL := 200.0;
    rDtMs         : REAL := 5.0;
END_VAR
VAR_OUTPUT
    nScanNode : INT;
    nMissing  : INT;
    nMismatch : INT;
    bDone     : BOOL;
END_VAR
VAR
    bPrevStart : BOOL;
    rWaitMs    : REAL;
END_VAR

IF (NOT bEnable) THEN
    bDone := FALSE;
    RETURN;
END_IF

IF bStart AND (NOT bPrevStart) THEN
    nScanNode := 1;
    nMissing := 0;
    nMismatch := 0;
    bDone := FALSE;
    rWaitMs := 0.0;
END_IF
bPrevStart := bStart;

IF bDone OR (nScanNode < 1) THEN
    RETURN;
END_IF

IF bRespArrived THEN
    IF nRespNode <> nScanNode THEN
        nMismatch := nMismatch + 1;
    END_IF
    nScanNode := nScanNode + 1;
    rWaitMs := 0.0;
ELSE
    rWaitMs := rWaitMs + rDtMs;
    IF rWaitMs > rTimeoutMs THEN
        nMissing := nMissing + 1;
        nScanNode := nScanNode + 1;
        rWaitMs := 0.0;
    END_IF
END_IF

IF nScanNode > nExpectMax THEN
    bDone := TRUE;
END_IF

END_FUNCTION_BLOCK
