(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmPriorityArbiter
 * 类型 (Type)           : FB（每扫描刷新，无跨周期记忆型输出）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 8 路报警的优先级仲裁：在同时存在的多路报警中选出「当前最应
 *                         被处置」的一路（优先级数字小者为高，同级取索引小者），并给出在
 *                         报警总数。HMI 报警条、蜂鸣器驱动、联锁优先级判断共用本块。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682（过程工业报警系统管理）
 *                         第 9 章「报警优先级与呈现」与 ISA-18.2 对优先级分派的要求，
 *                         以及 IEC 61131-3 第 3 版数组与选择逻辑语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         仅用 FOR/CASE/整数比较，零厂商方言、零外部依赖。
 * 接口约定 (Contract)   : 优先级 1 = 最高，0 或负数表示「未定义优先级」的路，其存在只计入
 *                         数量、不参与仲裁；全部未激活时 nActiveIdx=-1、nActivePrio=0、
 *                         bValid=FALSE，禁止把 0 当合法通道号使用。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn        : BOOL ｜ 使能；FALSE 时输出全清（用于检修旁路）
// [IN   ] aAlarm     : ARRAY[0..7] OF BOOL ｜ 8 路报警的激活状态
// [IN   ] aPrio      : ARRAY[0..7] OF INT  ｜ 对应优先级，1 最高；≤0 视为未定义
// [IN   ] bReset     : BOOL ｜ 强制清输出（不影响输入采样）
// [OUT  ] nActiveIdx : INT  ｜ 被选中通道索引 0..7；-1 = 当前无有效报警
// [OUT  ] nActivePrio : INT ｜ 被选中通道的优先级；0 = 无
// [OUT  ] nActiveCnt : INT  ｜ 当前激活的报警路数（含未定义优先级者）
// [OUT  ] bValid     : BOOL ｜ TRUE = nActiveIdx 可用
// 判定口径 / rule: 遍历 8 路，仅在 aAlarm[i]=TRUE 且 aPrio[i]>0 的候选中取最小优先级；
//   与当前最优优先级相等时不替换（保持低索引优先），保证输出稳定不抖动
// 调用示例 / usage: fbArb(bEn := TRUE, aAlarm := aAlm, aPrio := aPrio, bReset := FALSE);
//   IF fbArb.bValid THEN nShow := fbArb.nActiveIdx; END_IF;
// 扫描周期 / scan:  每扫描调用一次；纯组合逻辑，无内部状态跨周期残留，可放在任意周期任务
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmPriorityArbiter
VAR_INPUT
    bEn    : BOOL;
    aAlarm : ARRAY[0..7] OF BOOL;
    aPrio  : ARRAY[0..7] OF INT;
    bReset : BOOL;
END_VAR
VAR_OUTPUT
    nActiveIdx  : INT;
    nActivePrio : INT;
    nActiveCnt  : INT;
    bValid      : BOOL;
END_VAR
VAR
    i         : INT;
    nBestPrio : INT;
    nBestIdx  : INT;
    nCnt      : INT;
END_VAR

nBestPrio := 0;
nBestIdx := -1;
nCnt := 0;

IF bEn AND (NOT bReset) THEN
    FOR i := 0 TO 7 DO
        IF aAlarm[i] THEN
            nCnt := nCnt + 1;
            IF aPrio[i] > 0 THEN
                IF (nBestIdx < 0) OR (aPrio[i] < nBestPrio) THEN
                    nBestPrio := aPrio[i];
                    nBestIdx := i;
                END_IF;
            END_IF;
        END_IF;
    END_FOR;
END_IF;

nActiveCnt := nCnt;
IF nBestIdx >= 0 THEN
    nActiveIdx := nBestIdx;
    nActivePrio := nBestPrio;
    bValid := TRUE;
ELSE
    nActiveIdx := -1;
    nActivePrio := 0;
    bValid := FALSE;
END_IF;

END_FUNCTION_BLOCK
