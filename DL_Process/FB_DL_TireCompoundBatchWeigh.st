(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TireCompoundBatchWeigh
 * 类型 (Type)           : FB（有内部状态的状态机）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·轮胎（配料称量）
 * 功能 (Function)       : 密炼配料顺序称量与超差重称控制。按生胶→炭黑→油料的工艺
 *                         顺序逐项称量，每项须「稳定保持 tSettle」才确认读数，避免
 *                         动态称量把冲量当重量；某项超差即回退该项重称，重称次数超过
 *                         上限转拒收。顺序不可打乱：炭黑先于油料是为了让油被炭黑吸附，
 *                         先投油会造成胶料打滑、无法成团。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《橡胶工业手册》第三分册配料章
 *                         投料顺序与 GB/T 6038 橡胶配合剂称量允差口径；状态迁移独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；TON 为标准块。
 * 接口约定 (Contract)   : 各 *Done 为称量完成电平，*DevPct 为该组分相对偏差百分数（带符号）。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bStart        : BOOL ｜ 启动（上升沿起批）
// [IN   ] bRubberDone   : BOOL ｜ 生胶称量完成
// [IN   ] bCarbonDone   : BOOL ｜ 炭黑称量完成
// [IN   ] bOilDone      : BOOL ｜ 油料称量完成
// [IN   ] rRubberDevPct : REAL ｜ 生胶偏差 %
// [IN   ] rCarbonDevPct : REAL ｜ 炭黑偏差 %
// [IN   ] rOilDevPct    : REAL ｜ 油料偏差 %
// [IN   ] rTolPct       : REAL ｜ 允差 %
// [IN   ] nMaxRetry     : INT  ｜ 单项最大重称次数
// [IN   ] tSettle       : TIME ｜ 读数稳定保持时间
// [IN   ] bReset        : BOOL ｜ 复位
// [OUT  ] bDone         : BOOL ｜ 整批完成（锁存到复位或 bStart 撤销）
// [OUT  ] bReject       : BOOL ｜ 整批拒收（锁存）
// [OUT  ] nState        : INT  ｜ 0 待机 10 生胶 20 炭黑 30 油料 40 校核 50 重称 60 完成 70 拒收
// [OUT  ] nStep         : INT  ｜ 当前工序号 1 生胶 2 炭黑 3 油料
// [OUT  ] nRetry        : INT  ｜ 已重称次数
// [OUT  ] rWorstDevPct  : REAL ｜ 最差组分偏差 %
// 扫描周期 / scan:  50 ms 周期（称量稳定判定依赖定时器分辨率）
// 运行环境 / env:   IEC 61131-3 标准 ST；TON 每周期无条件调用；顺序写死，不可由 HMI 重排
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_TireCompoundBatchWeigh
VAR_INPUT
    bStart       : BOOL;   // 启动 / Start
    bRubberDone  : BOOL;   // 生胶完成 / Rubber weighed
    bCarbonDone  : BOOL;   // 炭黑完成 / Carbon weighed
    bOilDone     : BOOL;   // 油料完成 / Oil weighed
    rRubberDevPct: REAL;   // 生胶偏差 [%] / Rubber deviation [%]
    rCarbonDevPct: REAL;   // 炭黑偏差 [%] / Carbon deviation [%]
    rOilDevPct   : REAL;   // 油料偏差 [%] / Oil deviation [%]
    rTolPct      : REAL;   // 允差 [%] / Tolerance [%]
    nMaxRetry    : INT;    // 最大重称 [-]/ Max retries [-]
    tSettle      : TIME;   // 稳定保持 [s] / Settle time [s]
    bReset       : BOOL;   // 复位 / Reset
END_VAR
VAR_OUTPUT
    bDone        : BOOL;   // 完成 / Done
    bReject      : BOOL;   // 拒收 / Reject
    nState       : INT;    // 状态 / State
    nStep        : INT;    // 工序号 / Step index
    nRetry       : INT;    // 重称次数 / Retry count
    rWorstDevPct : REAL;   // 最差偏差 [%] / Worst deviation [%]
END_VAR
VAR
    tonSettle    : TON;    // 稳定计时 / Settle timer
    bStartOld    : BOOL;   // 上一周期启动 / Previous start
    bStepDone    : BOOL;   // 当前工序完成位 / Current step done flag
    rStepDevPct  : REAL;   // 当前工序偏差 [%] / Current step deviation [%]
    rAbsDev      : REAL;   // 偏差绝对值 [%] / Absolute deviation [%]
END_VAR
VAR CONSTANT
    ST_IDLE   : INT := 0;
    ST_RUBBER : INT := 10;
    ST_CARBON : INT := 20;
    ST_OIL    : INT := 30;
    ST_VERIFY : INT := 40;
    ST_REWEIGH: INT := 50;
    ST_DONE   : INT := 60;
    ST_REJECT : INT := 70;
    STEP_RUB  : INT := 1;
    STEP_CARB : INT := 2;
    STEP_OIL  : INT := 3;
    DL_EPS    : REAL := 1.0E-6;
END_VAR

// 段 1｜复位（最高优先级，任何态可复位）
IF bReset THEN
    nState := ST_IDLE;
    nStep := 0;
    nRetry := 0;
    bDone := FALSE;
    bReject := FALSE;
    rWorstDevPct := 0.0;
    tonSettle(IN := FALSE, PT := tSettle);
    bStartOld := bStart;
    RETURN;
END_IF;

// 段 2｜按当前工序取完成位与偏差（组合选择，避免每态重复赋值）
bStepDone := FALSE;
rStepDevPct := 0.0;
CASE nStep OF
    STEP_RUB:
        bStepDone := bRubberDone;
        rStepDevPct := rRubberDevPct;
    STEP_CARB:
        bStepDone := bCarbonDone;
        rStepDevPct := rCarbonDevPct;
    STEP_OIL:
        bStepDone := bOilDone;
        rStepDevPct := rOilDevPct;
ELSE
    bStepDone := FALSE;
    rStepDevPct := 0.0;
END_CASE;

// 段 3｜稳定计时：完成位保持 tSettle 才认读数（每周期无条件刷新）
tonSettle(IN := (nState <> ST_IDLE) AND bStepDone, PT := tSettle);

// 段 4｜启动沿
IF bStart AND NOT bStartOld AND nState = ST_IDLE THEN
    nState := ST_RUBBER;   // 生胶先投：胶料先行塑炼，炭黑才有载体
    nStep := STEP_RUB;
    nRetry := 0;
    bDone := FALSE;
    bReject := FALSE;
    rWorstDevPct := 0.0;
END_IF;
bStartOld := bStart;

// 段 5｜主状态机
CASE nState OF
    ST_IDLE:
        bDone := FALSE;
        bReject := FALSE;

    ST_RUBBER, ST_CARBON, ST_OIL:
        IF tonSettle.Q THEN
            rAbsDev := rStepDevPct;
            IF rAbsDev < 0.0 THEN
                rAbsDev := -rAbsDev;
            END_IF;
            IF rAbsDev > rWorstDevPct THEN
                rWorstDevPct := rAbsDev;
            END_IF;
            IF rAbsDev > rTolPct THEN
                nState := ST_REWEIGH;          // 超差回退本工序
            ELSE
                nStep := nStep + 1;
                CASE nStep OF
                    STEP_CARB:
                        nState := ST_CARBON;
                    STEP_OIL:
                        nState := ST_OIL;
                ELSE
                    nState := ST_VERIFY;        // 三道工序走完进校核
                END_CASE;
            END_IF;
        END_IF;

    ST_REWEIGH:
        nRetry := nRetry + 1;
        IF nRetry > nMaxRetry THEN
            nState := ST_REJECT;               // 重称用尽：整批拒收，不降级放行
        ELSE
            CASE nStep OF
                STEP_RUB:
                    nState := ST_RUBBER;
                STEP_CARB:
                    nState := ST_CARBON;
                STEP_OIL:
                    nState := ST_OIL;
            ELSE
                nState := ST_REJECT;           // 工序号非法，无法定位回退点
            END_CASE;
        END_IF;

    ST_VERIFY:
        IF rWorstDevPct <= rTolPct THEN
            nState := ST_DONE;
        ELSE
            nState := ST_REWEIGH;
        END_IF;

    ST_DONE:
        bDone := TRUE;
        IF NOT bStart THEN
            nState := ST_IDLE;                 // 批次结束由启动位撤销触发
        END_IF;

    ST_REJECT:
        bReject := TRUE;
        IF NOT bStart THEN
            nState := ST_IDLE;
        END_IF;

ELSE
    nState := ST_IDLE;                         // 非法态兜底
    bDone := FALSE;
    bReject := FALSE;
END_CASE;

END_FUNCTION_BLOCK
