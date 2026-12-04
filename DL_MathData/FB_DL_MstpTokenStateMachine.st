(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MstpTokenStateMachine
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·BACnet MS/TP 令牌环
 * 功能 (Function)       :
 *   MS/TP 令牌主状态机：无令牌等待 → 持令牌可用 → 等待应答 → 交令牌。
 *   三个超时是规范硬值：T_no_token 500 ms、T_usage_timeout 100 ms、
 *   T_reply_timeout 255 ms。把 T_usage 设成"等业务处理完"会让令牌在单站长期
 *   滞留，环上其他站全部饿死，而现场现象只是"网络变慢"，很难联想到令牌参数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE 135-2020 第 9.5 节
 *                         （令牌传递流程与 T_no_token / T_usage_timeout /
 *                         T_reply_timeout 定义）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；TON 每拍刷新
 * 接口约定 (Contract)   : 只输出"该做什么"，收发由上层驱动，便于单测
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   bTokenSeen    : 本拍收到令牌帧
//   bFrameForUs   : 本拍收到发给本站的数据帧（需应答）
//   bReplySent    : 上层已把应答发出
//   nState : 0 停用 1 无令牌 2 持令牌 3 等应答 4 交令牌
// 计算口径 / formula: 纯状态迁移 + 三个 TON
// 调用示例 / usage:
//   fbTok(bEnable := TRUE, bTokenSeen := bTok, bFrameForUs := bForUs,
//         bReplySent := bSent, nState => nSt, bPassToken => bPass,
//         bWaitReply => bWait);
// 扫描周期 / 每 1..10 ms 调用（令牌环节拍远快于 100 ms 超时）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MstpTokenStateMachine
VAR_INPUT
    bEnable     : BOOL;   // 站使能
    bTokenSeen  : BOOL;   // 收到令牌
    bFrameForUs : BOOL;   // 收到需应答的帧
    bReplySent  : BOOL;   // 应答已发出
END_VAR
VAR_OUTPUT
    nState      : INT;    // 0..4
    bMaySend    : BOOL;   // 持令牌，可发一帧
    bPassToken  : BOOL;   // 本拍交令牌
    bWaitReply  : BOOL;   // 正在等应答
    bNoToken    : BOOL;   // 500 ms 无令牌（上层应发 PollForMaster）
    nTokenCount : DINT;   // 累计持令牌次数
END_VAR
VAR
    tonUse   : TON;   // 持令牌使用时限 100 ms
    tonNoTok : TON;   // 无令牌 500 ms
    tonReply : TON;   // 应答时限 255 ms
    bPrevUse : BOOL;
END_VAR

// 段 1｜定时器每拍无条件刷新
tonUse(IN := (nState = 2), PT := T#100MS);
tonNoTok(IN := bEnable AND (nState = 1), PT := T#500MS);
tonReply(IN := (nState = 3), PT := T#255MS);

// 段 2｜输出复位（每拍重算，避免旧值残留）
bMaySend := FALSE;
bPassToken := FALSE;
bWaitReply := FALSE;
bNoToken := FALSE;

// 段 3｜停用
IF NOT bEnable THEN
    nState := 0;
    RETURN;
END_IF;

// 段 4｜状态迁移
CASE nState OF
    0:
        nState := 1;
    1:
        bNoToken := tonNoTok.Q;
        IF bTokenSeen THEN
            nState := 2;
        END_IF;
    2:
        bMaySend := TRUE;
        IF bTokenSeen THEN
            nState := 2;                 // 重复令牌不重复计数
        ELSIF bFrameForUs THEN
            nState := 3;
        ELSIF tonUse.Q THEN
            nState := 4;                 // 用满 100 ms 主动交牌
        END_IF;
    3:
        bWaitReply := TRUE;
        IF bReplySent THEN
            nState := 4;
        ELSIF tonReply.Q THEN
            nState := 4;                 // 应答超时，交牌并置帧中止
        END_IF;
    4:
        bPassToken := TRUE;
        nState := 1;
ELSE
    nState := 0;
END_CASE;

// 段 5｜持令牌计数（上升沿）
IF (nState = 2) AND (NOT bPrevUse) THEN
    nTokenCount := nTokenCount + 1;
END_IF;
bPrevUse := (nState = 2);
END_FUNCTION_BLOCK
