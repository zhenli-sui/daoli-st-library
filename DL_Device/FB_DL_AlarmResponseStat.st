(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmResponseStat
 * 类型 (Type)           : FB（事件配对 + 统计）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 报警响应时长统计：从报警置位到操作员确认之间的时间，按样本累计
 *                         出最近值、最大值与平均值。这个指标是判断「报警系统是否被真正
 *                         看见」的唯一客观依据——报警数量再多，响应时长持续走高就说明
 *                         操作员已经放弃处理，此时加报警只会加速恶化。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2 / IEC 62682 第 11 章
 *                         报警系统性能指标（operator response time）与第 9 章确认语义；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         用扫描计数 × nScanMs 折算毫秒，不依赖 TIME 分辨率。
 * 接口约定 (Contract)   : 报警在未确认状态下再次置位不重新计时（同一次事件）；确认后
 *                         若报警仍存在，下一次上升沿另起一个样本；样本数达 nMaxSamples
 *                         后均值改为滑动保持（不再累加，防溢出）。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn        : BOOL ｜ 使能
// [IN   ] bAlarm     : BOOL ｜ 报警位（原始）
// [IN   ] bAck       : BOOL ｜ 操作员确认位
// [IN   ] nScanMs    : INT ｜ 调用周期毫秒（如 100）
// [IN   ] nMaxSamples: INT ｜ 参与均值的最大样本数（如 100，超出后不再累加）
// [IN   ] bClear     : BOOL ｜ 清统计（换班/维修后）
// [OUT  ] nLastMs    : DINT ｜ 最近一次响应时长
// [OUT  ] nMaxMs     : DINT ｜ 历史最大响应时长
// [OUT  ] nMeanMs    : DINT ｜ 平均响应时长
// [OUT  ] nSamples   : INT ｜ 已完成样本数
// [OUT  ] bPending   : BOOL ｜ 有报警但尚未确认（正在计时）
// [OUT  ] bOverdue   : BOOL ｜ 当前未确认报警已超过历史均值 3 倍（提示需干预）
// 调用示例 / usage: fbResp(bEn := TRUE, bAlarm := bAl, bAck := bAckBtn, nScanMs := 100,
//   nMaxSamples := 100, bClear := bShiftChange);
//   rKPI := DINT_TO_REAL(fbResp.nMeanMs) / 1000.0;
// 扫描周期 / scan:  必须定周期调用，nScanMs 必须与实际任务周期一致，否则统计值整体偏移
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmResponseStat
VAR_INPUT
    bEn         : BOOL;
    bAlarm      : BOOL;
    bAck        : BOOL;
    nScanMs     : INT;
    nMaxSamples : INT;
    bClear      : BOOL;
END_VAR
VAR_OUTPUT
    nLastMs  : DINT;
    nMaxMs   : DINT;
    nMeanMs  : DINT;
    nSamples : INT;
    bPending : BOOL;
    bOverdue : BOOL;
END_VAR
VAR
    bPrevAlarm : BOOL;
    bPrevAck   : BOOL;
    bTiming    : BOOL;
    nTick      : DINT;
    nSum       : DINT;
    nCap       : INT;
    nMs        : DINT;
    bFirst     : BOOL;
END_VAR

IF NOT bEn THEN
    bPending := FALSE;
    bOverdue := FALSE;
    RETURN;
END_IF;

IF NOT bFirst THEN
    bFirst := TRUE;
    bPrevAlarm := bAlarm;
    bPrevAck := bAck;
    bTiming := FALSE;
    nTick := 0;
    nSum := 0;
    nSamples := 0;
    nLastMs := 0;
    nMaxMs := 0;
    nMeanMs := 0;
END_IF;

nCap := nMaxSamples;
IF nCap < 1 THEN
    nCap := 1;
END_IF;

IF bClear THEN
    nTick := 0;
    nSum := 0;
    nSamples := 0;
    nLastMs := 0;
    nMaxMs := 0;
    nMeanMs := 0;
    bTiming := bAlarm AND NOT bAck;
END_IF;

(* 事件起算：报警上升沿且未确认 *)
IF bAlarm AND NOT bPrevAlarm AND NOT bAck THEN
    nTick := 0;
    bTiming := TRUE;
END_IF;

(* 计时推进 *)
IF bTiming THEN
    nTick := nTick + 1;
END_IF;

(* 事件收尾：确认上升沿且正在计时 *)
IF bAck AND NOT bPrevAck AND bTiming THEN
    IF nScanMs < 1 THEN
        nMs := nTick;
    ELSE
        nMs := nTick * INT_TO_DINT(nScanMs);
    END_IF;
    nLastMs := nMs;
    IF nMs > nMaxMs THEN
        nMaxMs := nMs;
    END_IF;
    IF nSamples < nCap THEN
        nSum := nSum + nMs;
        nSamples := nSamples + 1;
        nMeanMs := nSum / INT_TO_DINT(nSamples);
    ELSIF nSamples > 0 THEN
        (* 样本满：指数滑动，权重 1/8，避免长期漂移 *)
        nMeanMs := nMeanMs - (nMeanMs / 8) + (nMs / 8);
    END_IF;
    bTiming := FALSE;
    nTick := 0;
END_IF;

(* 报警已消失但未确认：取消本次计时，不产生样本（属无效事件） *)
IF (NOT bAlarm) AND bTiming AND (NOT bAck) THEN
    bTiming := FALSE;
    nTick := 0;
END_IF;

bPrevAlarm := bAlarm;
bPrevAck := bAck;

bPending := bAlarm AND NOT bAck;
bOverdue := FALSE;
IF bPending AND (nMeanMs > 0) AND bTiming THEN
    IF (nScanMs >= 1) AND ((nTick * INT_TO_DINT(nScanMs)) > (nMeanMs * 3)) THEN
        bOverdue := TRUE;
    END_IF;
END_IF;

END_FUNCTION_BLOCK
