(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimLineBatchCampaign
 * 类型 (Type)           : FB（有内部状态的状态机）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真（批次战役）
 * 功能 (Function)       : 批次战役仿真：连续生产到批量上限后转入清洗/换型，再回到
 *                         生产。战役化的意义是把换型与清洗成本摊到大批量上，但战役过
 *                         长会积压订单、过短则损失产能；本块给出每战役实际产出、换型
 *                         占比与累计战役数，供经济批量比对。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《生产计划与控制》经济批量与
 *                         战役排产（campaign scheduling）口径；状态迁移为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；TON 为标准块。
 * 接口约定 (Contract)   : 出件上升沿计一件；清洗与换型时长由输入给定。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bStart      : BOOL ｜ 启动战役
// [IN   ] bPartOut    : BOOL ｜ 出件信号（上升沿计一件）
// [IN   ] nBatchMax   : INT  ｜ 单战役批量上限 件
// [IN   ] tClean      : TIME ｜ 清洗时长
// [IN   ] tChangeover : TIME ｜ 换型时长
// [IN   ] bReset      : BOOL ｜ 复位
// [OUT  ] nState      : INT  ｜ 0 待机 10 生产 20 清洗 30 换型
// [OUT  ] nCampaignOut: INT  ｜ 本战役已产 件
// [OUT  ] nCampaigns  : INT  ｜ 累计完成战役数
// [OUT  ] rNonProdPct : REAL ｜ 非生产时间占比 %
// [OUT  ] bCampaignDone: BOOL ｜ 战役完成脉冲
// 扫描周期 / scan:  50 ms 周期
// 运行环境 / env:   IEC 61131-3 标准 ST；批量按件计，清洗/换型按时间计
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimLineBatchCampaign
VAR_INPUT
    bStart      : BOOL;   // 启动 / Start
    bPartOut    : BOOL;   // 出件 / Part out
    nBatchMax   : INT;    // 批量上限 [-]/ Batch ceiling [-]
    tClean      : TIME;   // 清洗 [s] / Cleaning time [s]
    tChangeover : TIME;   // 换型 [s] / Changeover time [s]
    bReset      : BOOL;   // 复位 / Reset
END_VAR
VAR_OUTPUT
    nState        : INT;    // 状态 / State
    nCampaignOut  : INT;    // 本战役产出 [-]/ Output this campaign [-]
    nCampaigns    : INT;    // 累计战役 [-]/ Campaign count [-]
    rNonProdPct   : REAL;   // 非生产占比 [%] / Non-productive share [%]
    bCampaignDone : BOOL;   // 战役完成 / Campaign done
END_VAR
VAR
    bOld        : BOOL;
    tonClean    : TON;
    tonChange   : TON;
    tonProd     : TON;      // 生产计时（用于占比）
    tNonProd    : TIME;     // 非生产累计 / Non-productive accumulated
    tTotal      : TIME;     // 总累计 / Total accumulated
END_VAR
VAR CONSTANT
    ST_IDLE  : INT := 0;
    ST_PROD  : INT := 10;
    ST_CLEAN : INT := 20;
    ST_CHG   : INT := 30;
END_VAR

// 段 1｜复位
IF bReset THEN
    nState := ST_IDLE;
    nCampaignOut := 0;
    nCampaigns := 0;
    rNonProdPct := 0.0;
    bCampaignDone := FALSE;
    tNonProd := T#0S;
    tTotal := T#0S;
    bOld := bPartOut;
    tonClean(IN := FALSE, PT := tClean);
    tonChange(IN := FALSE, PT := tChangeover);
    tonProd(IN := FALSE, PT := T#24H);
    RETURN;
END_IF;

// 段 2｜定时器无条件刷新（清洗/换型按状态计时，生产计时用于占比）
tonClean(IN := (nState = ST_CLEAN), PT := tClean);
tonChange(IN := (nState = ST_CHG), PT := tChangeover);
tonProd(IN := (nState = ST_PROD), PT := T#24H);

// 段 3｜出件计数（仅生产态计，清洗中出件属设备余料，不记战役）
IF bPartOut AND NOT bOld AND nState = ST_PROD THEN
    nCampaignOut := nCampaignOut + 1;
END_IF;
bOld := bPartOut;

// 段 4｜主状态机
CASE nState OF
    ST_IDLE:
        bCampaignDone := FALSE;
        IF bStart THEN
            nState := ST_PROD;
            nCampaignOut := 0;
        END_IF;

    ST_PROD:
        bCampaignDone := FALSE;
        IF NOT bStart THEN
            nState := ST_IDLE;             // 停机取消，不结算战役
        ELSIF nBatchMax > 0 AND nCampaignOut >= nBatchMax THEN
            nState := ST_CLEAN;            // 达标先清洗再换型
            tNonProd := tNonProd + tClean;
        END_IF;

    ST_CLEAN:
        IF tonClean.Q THEN
            nState := ST_CHG;
            tNonProd := tNonProd + tChangeover;
        END_IF;

    ST_CHG:
        IF tonChange.Q THEN
            nCampaigns := nCampaigns + 1;
            nCampaignOut := 0;
            bCampaignDone := TRUE;         // 单周期脉冲
            nState := ST_PROD;
        END_IF;

ELSE
    nState := ST_IDLE;                     // 非法态兜底
    bCampaignDone := FALSE;
END_CASE;

// 段 5｜非生产时间占比（累计量在状态迁移时按标称时长累加，不依赖实际计时抖动）
tTotal := tNonProd + tonProd.ET;
IF tTotal > T#0S THEN
    rNonProdPct := (TIME_TO_REAL(tNonProd) / TIME_TO_REAL(tTotal)) * 100.0;
ELSE
    rNonProdPct := 0.0;
END_IF;

END_FUNCTION_BLOCK
