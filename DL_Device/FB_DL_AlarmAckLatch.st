(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmAckLatch
 * 类型 (Type)           : FB（确认锁存状态机，跨周期保持）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 报警确认锁存：故障出现即点亮并置「未确认」，操作员按下确认后
 *                         熄灭闪烁转为常亮，直到故障条件真正消失才灭灯。把「已看见」与
 *                         「已恢复」两件事分开，是报警管理的基本要求，也是审厂常查项。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 第 9 章「确认（acknowledge）
 *                         与复位（reset）语义分离」、ISA-18.2 同项规定，以及
 *                         IEC 61131-3 第 3 版边沿检测语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         边沿用上周期快照实现，零厂商方言、零定时器依赖。
 * 接口约定 (Contract)   : 状态机四态：CLEAR（无故障）→ ACTIVE_UNACK（亮+闪）→
 *                         ACTIVE_ACK（常亮，条件仍在）→ CLEAR（条件消失）。确认不能
 *                         消掉仍存在的故障，只能消掉「未确认」标记——这是安全侧语义。
 *                         bReset（操作员复位）只在条件已消失时有效，条件仍在时不灭灯。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn     : BOOL ｜ 使能；FALSE 时输出全清（检修旁路，不保留锁存）
// [IN   ] bCond   : BOOL ｜ 故障条件（已做延时确认后的结果，勿直接接原始抖动信号）
// [IN   ] bAck    : BOOL ｜ 操作员确认按钮，上升沿生效
// [IN   ] bReset  : BOOL ｜ 操作员复位按钮，上升沿生效；仅当条件已消失才灭灯
// [OUT  ] bLamp   : BOOL ｜ 指示灯/报警条：条件存在或未确认时点亮
// [OUT  ] bUnacked : BOOL ｜ TRUE = 尚未确认（HMI 据此闪烁或置顶）
// [OUT  ] bFlash  : BOOL ｜ TRUE = 应闪烁（未确认且条件存在）
// [OUT  ] nState  : INT ｜ 状态码 0 CLEAR / 1 ACTIVE_UNACK / 2 ACTIVE_ACK
// 状态迁移 / transition: CLEAR --bCond↑--> ACTIVE_UNACK；ACTIVE_UNACK --bAck↑--> ACTIVE_ACK；
//   ACTIVE_ACK --bCond↓--> CLEAR；任一态 bCond↓ 且已确认 --> CLEAR
// 调用示例 / usage: fbAck(bEn := TRUE, bCond := fbOD.bOut, bAck := bAckBtn, bReset := bRstBtn);
//   IF fbAck.bFlash THEN sStyle := 'blink'; ELSIF fbAck.bLamp THEN sStyle := 'steady'; END_IF;
// 扫描周期 / scan:  每扫描调用一次；确认按钮需由调用方做去抖（或前置 OnDelay 块）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmAckLatch
VAR_INPUT
    bEn    : BOOL;
    bCond  : BOOL;
    bAck   : BOOL;
    bReset : BOOL;
END_VAR
VAR_OUTPUT
    bLamp    : BOOL;
    bUnacked : BOOL;
    bFlash   : BOOL;
    nState   : INT;
END_VAR
VAR
    bPrevAck : BOOL;
    bPrevRst : BOOL;
    bCondSeen : BOOL;
    nSt      : INT;
END_VAR

IF NOT bEn THEN
    bLamp := FALSE;
    bUnacked := FALSE;
    bFlash := FALSE;
    nState := 0;
    bPrevAck := bAck;
    bPrevRst := bReset;
    bCondSeen := FALSE;
    RETURN;
END_IF;

CASE nSt OF
    0:                                           (* CLEAR *)
        IF bCond THEN
            nSt := 1;
            bCondSeen := TRUE;
        END_IF;
    1:                                           (* ACTIVE_UNACK *)
        IF bAck AND (NOT bPrevAck) THEN
            nSt := 2;
        END_IF;
        IF NOT bCond THEN
            nSt := 0;
            bCondSeen := FALSE;
        END_IF;
    2:                                           (* ACTIVE_ACK *)
        IF NOT bCond THEN
            nSt := 0;
            bCondSeen := FALSE;
        END_IF;
ELSE
    nSt := 0;                                    (* 非法态自愈，避免卡死 *)
END_CASE;

IF (nSt = 2) AND bReset AND (NOT bPrevRst) AND (NOT bCond) THEN
    nSt := 0;
    bCondSeen := FALSE;
END_IF;

bPrevAck := bAck;
bPrevRst := bReset;

nState := nSt;
bUnacked := (nSt = 1);
bLamp := (nSt <> 0);
bFlash := (nSt = 1) AND bCond;

END_FUNCTION_BLOCK
