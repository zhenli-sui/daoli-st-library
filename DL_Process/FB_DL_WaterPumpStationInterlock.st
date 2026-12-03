(*==============================================================================
 * 组件名称 (Component)  : FB_DL_WaterPumpStationInterlock
 * 类型 (Type)           : FB（液位启停 + 干转保护状态机，跨周期保持）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 泵站/集水井水泵控制：按液位高低启停（带死区，避免液位在单点
 *                         附近反复启停），运行中若流量信号消失超过设定时长即判干转跳闸
 *                         并锁存——干转烧机械密封是污水泵房第一大故障原因。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 50265《泵站设计标准》对进水池
 *                         水位与机组启停水位的要求、CJJ 58 对泵组干转与空化防护的规定，
 *                         以及 IEC 61131-3 第 3 版 TON 与状态机语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         仅依赖标准 TON，零厂商方言。
 * 接口约定 (Contract)   : 干转跳闸为锁存型，必须 bReset 上升沿且液位已回升到 fStopLevel
 *                         以上、流量恢复后才允许再启（防止复位后立刻又抽空）。液位单位
 *                         与调用方一致即可（m 或 %），本块只做数值比较，不做单位换算。
 *                         bStopLevel ≥ bStartLevel 视为配置错误（启停水位倒置），置 bErr。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn         : BOOL  ｜ 使能；FALSE 时停泵并清状态（不保留跳闸锁存）
// [IN   ] fLevel      : LREAL ｜ 当前液位（m 或 %）
// [IN   ] fStartLevel : LREAL ｜ 启泵水位（高）
// [IN   ] fStopLevel  : LREAL ｜ 停泵水位（低），须低于启泵水位
// [IN   ] bFlowOk     : BOOL  ｜ 运行中流量/电流反馈正常（TRUE = 有流量）
// [IN   ] tDryDelay   : TIME  ｜ 干转确认延时，如 T#10S
// [IN   ] bReset      : BOOL  ｜ 跳闸复位，上升沿生效
// [OUT  ] bPumpCmd    : BOOL  ｜ 水泵启动指令
// [OUT  ] nState      : INT  ｜ 0 停 / 1 运行 / 2 干转跳闸
// [OUT  ] bDryTrip    : BOOL  ｜ TRUE = 处于干转跳闸锁存
// [OUT  ] tRunLevel   : LREAL ｜ 当前液位与停泵水位的差值（供 HMI 显示余量）
// [OUT  ] bErr        : BOOL  ｜ TRUE = 启停水位配置倒置
// 状态迁移 / transition: STOP --fLevel≥fStartLevel--> RUN；RUN --fLevel≤fStopLevel--> STOP；
//   RUN --流量消失持续 tDryDelay--> TRIP；TRIP --bReset↑ 且 fLevel>fStopLevel 且 bFlowOk--> STOP
// 调用示例 / usage: fbPS(bEn := TRUE, fLevel := fSump, fStartLevel := 1.2,
//   fStopLevel := 0.6, bFlowOk := bPumpFlow, tDryDelay := T#10S, bReset := bRstBtn);
//   bPumpStart := fbPS.bPumpCmd;
// 扫描周期 / scan:  每扫描调用一次；干转确认延时须显著大于启动加速度时间（≥5s 起）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_WaterPumpStationInterlock
VAR_INPUT
    bEn         : BOOL;
    fLevel      : LREAL;
    fStartLevel : LREAL;
    fStopLevel  : LREAL;
    bFlowOk     : BOOL;
    tDryDelay   : TIME;
    bReset      : BOOL;
END_VAR
VAR_OUTPUT
    bPumpCmd  : BOOL;
    nState    : INT;
    bDryTrip  : BOOL;
    tRunLevel : LREAL;
    bErr      : BOOL;
END_VAR
VAR
    tonDry   : TON;
    bPrevRst : BOOL;
    nSt      : INT;
END_VAR

bErr := FALSE;

IF NOT bEn THEN
    nSt := 0;
    bPumpCmd := FALSE;
    bDryTrip := FALSE;
    nState := 0;
    tRunLevel := fLevel - fStopLevel;
    bPrevRst := bReset;
    tonDry(IN := FALSE, PT := tDryDelay);
    RETURN;
END_IF;

IF fStopLevel >= fStartLevel THEN
    bErr := TRUE;                                (* 水位配置倒置：拒绝运行 *)
    bPumpCmd := FALSE;
    nState := nSt;
    bDryTrip := (nSt = 2);
    RETURN;
END_IF;

CASE nSt OF
    0:                                           (* STOP *)
        tonDry(IN := FALSE, PT := tDryDelay);
        IF fLevel >= fStartLevel THEN
            nSt := 1;
        END_IF;
    1:                                           (* RUN *)
        IF fLevel <= fStopLevel THEN
            nSt := 0;
            tonDry(IN := FALSE, PT := tDryDelay);
        ELSE
            IF bFlowOk THEN
                tonDry(IN := FALSE, PT := tDryDelay);   (* 有流量：计时归零 *)
            ELSE
                tonDry(IN := TRUE, PT := tDryDelay);
                IF tonDry.Q THEN
                    nSt := 2;                    (* 干转：跳闸锁存 *)
                END_IF;
            END_IF;
        END_IF;
    2:                                           (* TRIP *)
        tonDry(IN := FALSE, PT := tDryDelay);
        IF bReset AND (NOT bPrevRst) THEN
            IF (fLevel > fStopLevel) AND bFlowOk THEN
                nSt := 0;
            END_IF;
        END_IF;
ELSE
    nSt := 0;                                    (* 非法态自愈 *)
END_CASE;

bPrevRst := bReset;

nState := nSt;
bPumpCmd := (nSt = 1);
bDryTrip := (nSt = 2);
tRunLevel := fLevel - fStopLevel;

END_FUNCTION_BLOCK
