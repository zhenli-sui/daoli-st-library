(*==============================================================================
 * 组件名称 (Component)  : FB_DL_WaterFilterBackwashSeq
 * 类型 (Type)           : FB（四步反冲洗时序状态机，跨周期保持）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 砂滤/多介质过滤器反冲洗时序：按「压差超限 / 运行超时 / 人工触发」
 *                         三种条件启动，依次执行气冲—气水同冲—水冲—正洗排放四步，每步
 *                         定时推进并输出相应阀位，结束后计入冲洗次数。把老师傅的时序
 *                         卡片变成可复现的状态机，是新员工顶班不失手的保证。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CJJ 58《城镇供水厂运行维护及安全
 *                         技术规程》滤池反冲洗章节（气冲/水冲/正洗顺序与水冲强度要求）、
 *                         GB 50013 滤池设计章节，以及 IEC 61131-3 第 3 版 CASE 状态机
 *                         语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         单 TON 复用切换阶段时长，零厂商方言。
 * 接口约定 (Contract)   : 各步时长 ≤0 时该步被跳过（便于只做水冲的简易站）；反冲洗进行中
 *                         不接受新的启动请求（bBusy 期间触发被忽略，不排队），避免中途
 *                         重入导致阀位错乱。阀位输出为「指令」而非阀位反馈，反馈核对由
 *                         上层做；本块不判断阀门是否真的到位。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn         : BOOL  ｜ 使能；FALSE 时全阀关闭、退出时序
// [IN   ] bStartReq   : BOOL  ｜ 人工启动请求，上升沿有效
// [IN   ] fDP         : LREAL ｜ 当前滤层压差 kPa（或 mH2O，单位不影响本块）
// [IN   ] fDPTrip     : LREAL ｜ 压差反冲洗阈值，如 0.05 MPa 对应值
// [IN   ] tSinceLast  : TIME  ｜ 距上次反冲洗的累计运行时间（由调用方计时后传入）
// [IN   ] tInterval   : TIME  ｜ 最长运行间隔，如 T#24H；≤0 表示不按时间触发
// [IN   ] tBackwash   : TIME  ｜ 气冲时长，如 T#3M
// [IN   ] tAirWater   : TIME  ｜ 气水同冲时长，如 T#4M
// [IN   ] tRinse      : TIME  ｜ 水冲时长，如 T#5M
// [IN   ] tSettle     : TIME  ｜ 正洗排放（恢复过滤）时长，如 T#2M
// [IN   ] bReset      : BOOL  ｜ 中止并回到空闲，上升沿有效（异常时人工干预）
// [OUT  ] nStep       : INT   ｜ 0 空闲 / 1 气冲 / 2 气水同冲 / 3 水冲 / 4 正洗
// [OUT  ] bValveIn    : BOOL  ｜ 进水阀（过滤工况开）
// [OUT  ] bValveOut   : BOOL  ｜ 出水阀（过滤工况开）
// [OUT  ] bValveDrain : BOOL  ｜ 排水阀（冲洗工况开）
// [OUT  ] bAirScour   : BOOL  ｜ 反冲洗风机/进气阀
// [OUT  ] bBusy       : BOOL  ｜ TRUE = 反冲洗进行中（上层应闭锁该滤池出水）
// [OUT  ] nCycles     : INT   ｜ 累计完成的反冲洗次数
// [OUT  ] bTrigger    : BOOL  ｜ TRUE = 本扫描由自动条件（压差/超时）触发
// 状态迁移 / transition: 0 --触发--> 1 --tBackwash--> 2 --tAirWater--> 3 --tRinse-->
//   4 --tSettle--> 0（nCycles+1）；任一步时长≤0 则立即进入下一步
// 调用示例 / usage: fbBW(bEn := TRUE, bStartReq := bManualBw, fDP := fFilterDP,
//   fDPTrip := 0.055, tSinceLast := tSinceBw, tInterval := T#24H,
//   tBackwash := T#3M, tAirWater := T#4M, tRinse := T#5M, tSettle := T#2M,
//   bReset := bAbortBtn);
//   bFilterOutEnable := NOT fbBW.bBusy;
// 扫描周期 / scan:  每扫描调用一次；时序分辨率等于扫描周期，100ms 级任务足够
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_WaterFilterBackwashSeq
VAR_INPUT
    bEn        : BOOL;
    bStartReq  : BOOL;
    fDP        : LREAL;
    fDPTrip    : LREAL;
    tSinceLast : TIME;
    tInterval  : TIME;
    tBackwash  : TIME;
    tAirWater  : TIME;
    tRinse     : TIME;
    tSettle    : TIME;
    bReset     : BOOL;
END_VAR
VAR_OUTPUT
    nStep       : INT;
    bValveIn    : BOOL;
    bValveOut   : BOOL;
    bValveDrain : BOOL;
    bAirScour   : BOOL;
    bBusy       : BOOL;
    nCycles     : INT;
    bTrigger    : BOOL;
END_VAR
VAR
    tonStep  : TON;
    bPrevReq : BOOL;
    bPrevRst : BOOL;
    nSt      : INT;
    nCyc     : INT;
    tNeed    : TIME;
    bAuto    : BOOL;
END_VAR

bTrigger := FALSE;

IF NOT bEn THEN
    nSt := 0;
    nStep := 0;
    bValveIn := FALSE;
    bValveOut := FALSE;
    bValveDrain := FALSE;
    bAirScour := FALSE;
    bBusy := FALSE;
    nCycles := nCyc;
    bPrevReq := bStartReq;
    bPrevRst := bReset;
    tonStep(IN := FALSE, PT := tBackwash);
    RETURN;
END_IF;

IF bReset AND (NOT bPrevRst) THEN
    nSt := 0;
    tonStep(IN := FALSE, PT := tBackwash);
    bPrevRst := bReset;
    bPrevReq := bStartReq;
    nStep := 0;
    bBusy := FALSE;
    RETURN;
END_IF;
bPrevRst := bReset;

bAuto := FALSE;
IF nSt = 0 THEN
    IF bStartReq AND (NOT bPrevReq) THEN
        bAuto := FALSE;
        bTrigger := FALSE;
        nSt := 1;
    ELSIF fDP >= fDPTrip THEN
        bAuto := TRUE;
        bTrigger := TRUE;
        nSt := 1;
    ELSIF (tInterval > T#0S) AND (tSinceLast >= tInterval) THEN
        bAuto := TRUE;
        bTrigger := TRUE;
        nSt := 1;
    END_IF;
END_IF;
bPrevReq := bStartReq;

(* 默认阀位：过滤工况（进水开、出水开、排水关、无气冲） *)
bValveIn := (nSt = 0) OR (nSt = 3) OR (nSt = 4);
bValveOut := (nSt = 0) OR (nSt = 4);
bValveDrain := (nSt = 1) OR (nSt = 2) OR (nSt = 3);
bAirScour := (nSt = 1) OR (nSt = 2);

CASE nSt OF
    0:
        tonStep(IN := FALSE, PT := tBackwash);
    1:
        tNeed := tBackwash;
        IF tNeed <= T#0S THEN
            nSt := 2;
            tonStep(IN := FALSE, PT := tAirWater);
        ELSE
            tonStep(IN := TRUE, PT := tNeed);
            IF tonStep.Q THEN
                nSt := 2;
                tonStep(IN := FALSE, PT := tAirWater);
            END_IF;
        END_IF;
    2:
        tNeed := tAirWater;
        IF tNeed <= T#0S THEN
            nSt := 3;
            tonStep(IN := FALSE, PT := tRinse);
        ELSE
            tonStep(IN := TRUE, PT := tNeed);
            IF tonStep.Q THEN
                nSt := 3;
                tonStep(IN := FALSE, PT := tRinse);
            END_IF;
        END_IF;
    3:
        tNeed := tRinse;
        IF tNeed <= T#0S THEN
            nSt := 4;
            tonStep(IN := FALSE, PT := tSettle);
        ELSE
            tonStep(IN := TRUE, PT := tNeed);
            IF tonStep.Q THEN
                nSt := 4;
                tonStep(IN := FALSE, PT := tSettle);
            END_IF;
        END_IF;
    4:
        tNeed := tSettle;
        IF tNeed <= T#0S THEN
            nCyc := nCyc + 1;
            nSt := 0;
            tonStep(IN := FALSE, PT := tBackwash);
        ELSE
            tonStep(IN := TRUE, PT := tNeed);
            IF tonStep.Q THEN
                nCyc := nCyc + 1;
                nSt := 0;
                tonStep(IN := FALSE, PT := tBackwash);
            END_IF;
        END_IF;
ELSE
    nSt := 0;                                    (* 非法态自愈，避免阀位卡在冲洗态 *)
END_CASE;

nStep := nSt;
bBusy := (nSt <> 0);
nCycles := nCyc;

END_FUNCTION_BLOCK
