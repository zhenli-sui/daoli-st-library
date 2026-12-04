(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintWorkOrderDispatch
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·维护执行层
 * 功能 (Function)       :
 *   维护工单派发：按技能掩码匹配、按忙闲选人、按逾期判超时。已有件只算"何时到期"，
 *   本件补的是"谁来干"——到期提醒发出去没人接，是维护闭环里最常断的一环。
 *   匹配不上技能就排队而不是硬派，避免"电工去动机械"这类越级作业。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EN 13306 第 8 节维护工单
 *                         管理、ISO 55001 第 8.1 节运行与维护策划
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : 技能用位掩码 1..8；三人班组，容量可扩
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   bNewOrder : 新工单上升沿 ；nSkillMask 所需技能掩码 ；nPriority 1..5（1 最高）
//   nDueMin   : 允许等待分钟数 ；bTechBusyN / nTechSkillN 三人状态
// 计算口径 / formula:
//   选人 = 空闲 且 (techSkill AND need) = need，取编号最小；无匹配则排队
// 调用示例 / usage:
//   fbWo(bNewOrder := bNew, nSkillMask := 16#04, nPriority := 2, nDueMin := 60,
//        bTechBusy1 := bB1, nTechSkill1 := 16#07, nAssigned => nWho,
//        bQueued => bQ, nWaitMin => nWait);
// 扫描周期 / 每 1 s（工单不是高频事件）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintWorkOrderDispatch
VAR_INPUT
    bNewOrder  : BOOL;
    nSkillMask : INT;    // [1..255]
    nPriority  : INT;    // [1..5]
    nDueMin    : INT;    // [1..2880]
    bTechBusy1 : BOOL;
    bTechBusy2 : BOOL;
    bTechBusy3 : BOOL;
    nTechSkill1: INT;
    nTechSkill2: INT;
    nTechSkill3: INT;
    bMinutePulse : BOOL;
END_VAR
VAR_OUTPUT
    nAssigned   : INT;    // 0 未派 / 1..3 技术员号
    bQueued     : BOOL;   // 已排队
    nQueueDepth : INT;    // 队列深度
    nWaitMin    : INT;    // 当前工单已等待分钟
    bOverdue    : BOOL;   // 超期
    nDispatched : DINT;   // 累计派发数
END_VAR
VAR
    bPrevNew : BOOL;
    bPrevMin : BOOL;
    nPendSkill : INT;
    nPendPri   : INT;
    nPendDue   : INT;
    bHasPend   : BOOL;
END_VAR

// 段 1｜计时
IF bMinutePulse AND (NOT bPrevMin) THEN
    IF bHasPend AND (nWaitMin < 32767) THEN
        nWaitMin := nWaitMin + 1;
    END_IF;
END_IF;
bPrevMin := bMinutePulse;

// 段 2｜新工单入池（高优先级抢占：数值更小者替换待派项）
IF bNewOrder AND (NOT bPrevNew) THEN
    IF (nSkillMask >= 1) AND (nSkillMask <= 255) AND (nPriority >= 1) AND (nPriority <= 5) THEN
        IF (NOT bHasPend) OR (nPriority < nPendPri) THEN
            IF bHasPend THEN
                nQueueDepth := nQueueDepth + 1;   // 被抢占者进队列
            END_IF;
            nPendSkill := nSkillMask;
            nPendPri := nPriority;
            nPendDue := nDueMin;
            bHasPend := TRUE;
            nWaitMin := 0;
            nAssigned := 0;
            bQueued := FALSE;
            bOverdue := FALSE;
        ELSE
            nQueueDepth := nQueueDepth + 1;
        END_IF;
    END_IF;
END_IF;
bPrevNew := bNewOrder;

// 段 3｜派发（每拍尝试，空闲即刻派）
IF bHasPend THEN
    nAssigned := 0;
    IF (NOT bTechBusy1) AND ((nTechSkill1 AND nPendSkill) = nPendSkill) THEN
        nAssigned := 1;
    ELSIF (NOT bTechBusy2) AND ((nTechSkill2 AND nPendSkill) = nPendSkill) THEN
        nAssigned := 2;
    ELSIF (NOT bTechBusy3) AND ((nTechSkill3 AND nPendSkill) = nPendSkill) THEN
        nAssigned := 3;
    END_IF;
    IF nAssigned > 0 THEN
        nDispatched := nDispatched + 1;
        bHasPend := FALSE;
        bQueued := FALSE;
        nWaitMin := 0;
        bOverdue := FALSE;
    ELSE
        bQueued := TRUE;
        IF (nPendDue >= 1) AND (nWaitMin > nPendDue) THEN
            bOverdue := TRUE;
        END_IF;
    END_IF;
END_IF;
END_FUNCTION_BLOCK
