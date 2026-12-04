(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MstpPollForMasterSeq
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·BACnet MS/TP 建环
 * 功能 (Function)       :
 *   建环/续环：从本站地址往上逐个邀约（Poll-For-Master），首个应答者即下一站；
 *   绕一圈无应答说明环上只有自己，应自我承认令牌。逐站等 50 ms，超时即换下一个，
 *   不能"一次喊全部"——MS/TP 是单令牌环，广播邀约会让多站同时应答造成冲突。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE 135-2020 第 9.5.3 节
 *                         （Poll-For-Master 建环流程、T_slot 与地址回绕规则）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；TON 每拍刷新
 * 接口约定 (Contract)   : 只给候选地址与"是否已建环"，实际发帧由上层完成
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nSelfMac  : 本站地址 [0..127]
//   nMaxMaster: 环内最大地址 [1..127]
//   bReplyOk  : 本拍收到 ReplyToPollForMaster
//   nCandidate: 当前正在邀约的地址
// 计算口径 / formula: 候选 = (prev + 1) 回绕到 1..nMaxMaster，跳过 nSelfMac
// 调用示例 / usage:
//   fbPfm(bStart := bRebuild, bReplyOk := bRply, nSelfMac := 5,
//         nMaxMaster := 20, nCandidate => nCand, nNextMaster => nNext,
//         bRingComplete => bDone);
// 扫描周期 / 每 1..10 ms 调用；站点等待 50 ms
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MstpPollForMasterSeq
VAR_INPUT
    bStart     : BOOL;   // 启动/重建环
    bReplyOk   : BOOL;   // 收到邀约应答
    nSelfMac   : INT;    // 本站地址 [0..127]
    nMaxMaster : INT;    // 环内最大地址 [1..127]
END_VAR
VAR_OUTPUT
    bSearching    : BOOL;   // 正在逐个邀约
    nCandidate    : INT;    // 当前候选地址
    nNextMaster   : INT;    // 找到的下一站（0 表示未找到）
    bRingComplete : BOOL;   // 建环结束（找到或确认单站）
    bSingleNode   : BOOL;   // 绕一圈无应答
    nPollCount    : DINT;   // 累计邀约次数
END_VAR
VAR
    tonSlot : TON;        // 单站等待 50 ms
    bPrevStart : BOOL;
    nStep : INT;
END_VAR

// 段 1｜定时器
tonSlot(IN := bSearching, PT := T#50MS);

// 段 2｜守卫
IF (nSelfMac < 0) OR (nSelfMac > 127) OR (nMaxMaster < 1) OR (nMaxMaster > 127) THEN
    bSearching := FALSE;
    bRingComplete := TRUE;
    bSingleNode := TRUE;
    RETURN;
END_IF;

// 段 3｜启动（上升沿）
IF bStart AND (NOT bPrevStart) THEN
    bSearching := TRUE;
    bRingComplete := FALSE;
    bSingleNode := FALSE;
    nNextMaster := 0;
    nStep := 0;
    IF (nSelfMac + 1) > nMaxMaster THEN
        nCandidate := 1;
    ELSE
        nCandidate := nSelfMac + 1;
    END_IF;
    IF nCandidate = nSelfMac THEN
        nCandidate := nSelfMac;          // 环内只有自己
        bSearching := FALSE;
        bRingComplete := TRUE;
        bSingleNode := TRUE;
    END_IF;
END_IF;
bPrevStart := bStart;

// 段 4｜逐个邀约
IF bSearching THEN
    IF bReplyOk THEN
        nNextMaster := nCandidate;
        bSearching := FALSE;
        bRingComplete := TRUE;
        bSingleNode := FALSE;
    ELSIF tonSlot.Q THEN
        nPollCount := nPollCount + 1;
        nStep := nStep + 1;
        // 下一候选：+1，回绕到 1，跳过本站
        IF (nCandidate + 1) > nMaxMaster THEN
            nCandidate := 1;
        ELSE
            nCandidate := nCandidate + 1;
        END_IF;
        IF nCandidate = nSelfMac THEN
            IF (nCandidate + 1) > nMaxMaster THEN
                nCandidate := 1;
            ELSE
                nCandidate := nCandidate + 1;
            END_IF;
        END_IF;
        // 已绕满一圈
        IF nStep > (nMaxMaster - 1) THEN
            bSearching := FALSE;
            bRingComplete := TRUE;
            bSingleNode := TRUE;
            nNextMaster := 0;
        END_IF;
    END_IF;
END_IF;
END_FUNCTION_BLOCK
