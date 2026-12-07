(*==============================================================================
 * 组件名称 (Component)  : FB_DL_FaultCodeTrend
 * 类型 (Type)           : FB（环形历史 + 前后半段比较）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 故障码趋势判定：把最近 16 次故障码压入环形缓冲，统计当前码的
 *                         出现次数，并用「后 8 次 vs 前 8 次」的差值作为趋势斜率，判断该
 *                         故障是在恶化还是收敛。维修决策依赖的不是「一共出过几次」，而是
 *                         「最近是不是越来越密」——同一条码从每班一次变成每小时一次，
 *                         才是必须停机处理的信号。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14224 故障事件记录与趋势分析
 *                         要求，以及 IEC 62682 第 12 章报警/事件趋势监视；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；一维定长数组。
 * 接口约定 (Contract)   : 仅当 bNewFault 上升沿时记录 nCode（0 保留为「无故障」，不记录）；
 *                         历史满 16 条后才给出斜率，未满时 bTrendValid=FALSE；
 *                         斜率 = 后半段次数 - 前半段次数，单位「次/半窗」。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn       : BOOL ｜ 使能
// [IN   ] nCode     : INT ｜ 当前故障码（0 = 无故障）
// [IN   ] bNewFault : BOOL ｜ 新故障事件脉冲（上升沿记录一次）
// [IN   ] bClear    : BOOL ｜ 清历史
// [OUT  ] nCount    : INT ｜ 当前码在窗口内出现次数
// [OUT  ] nFilled   : INT ｜ 窗口已填条数（0..16）
// [OUT  ] rSlope    : REAL ｜ 趋势斜率（正 = 恶化）
// [OUT  ] bRising   : BOOL ｜ 斜率 > 0 且窗口已满
// [OUT  ] bTrendValid: BOOL ｜ 窗口已满，斜率可信
// [OUT  ] nDistinct : INT ｜ 窗口内不同故障码个数（判断是否集中）
// 调用示例 / usage: fbTr(bEn := TRUE, nCode := nLastFault, bNewFault := bFaultEdge, bClear := FALSE);
//   IF fbTr.bRising AND fbTr.nCount >= 3 THEN bStopForService := TRUE; END_IF
// 扫描周期 / scan:  每周期调用一次（只关心上升沿），事件频率远低于周期，开销可忽略
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_FaultCodeTrend
VAR_INPUT
    bEn       : BOOL;
    nCode     : INT;
    bNewFault : BOOL;
    bClear    : BOOL;
END_VAR
VAR_OUTPUT
    nCount     : INT;
    nFilled    : INT;
    rSlope     : REAL;
    bRising    : BOOL;
    bTrendValid: BOOL;
    nDistinct  : INT;
END_VAR
VAR
    anHist  : ARRAY[0..15] OF INT;
    nPos    : INT;
    bPrev   : BOOL;
    bFirst  : BOOL;
    i       : INT;
    j       : INT;
    nFirst  : INT;
    nSecond : INT;
    nTmp    : INT;
    bDup    : BOOL;
END_VAR

nCount := 0;
nFilled := 0;
rSlope := 0.0;
bRising := FALSE;
bTrendValid := FALSE;
nDistinct := 0;

IF NOT bEn THEN
    RETURN;
END_IF;

IF NOT bFirst THEN
    bFirst := TRUE;
    nPos := 0;
    bPrev := bNewFault;
    FOR i := 0 TO 15 DO
        anHist[i] := 0;
    END_FOR;
END_IF;

IF bClear THEN
    nPos := 0;
    FOR i := 0 TO 15 DO
        anHist[i] := 0;
    END_FOR;
END_IF;

IF bNewFault AND NOT bPrev AND (nCode > 0) THEN
    anHist[nPos] := nCode;
    nPos := (nPos + 1) MOD 16;
END_IF;
bPrev := bNewFault;

(* 统计 *)
nFilled := 0;
FOR i := 0 TO 15 DO
    IF anHist[i] > 0 THEN
        nFilled := nFilled + 1;
        IF anHist[i] = nCode THEN
            nCount := nCount + 1;
        END_IF;
    END_IF;
END_FOR;

(* 不同码个数：逐条与前面比较去重 *)
nDistinct := 0;
FOR i := 0 TO 15 DO
    IF anHist[i] > 0 THEN
        bDup := FALSE;
        FOR j := 0 TO i - 1 DO
            IF (j >= 0) AND (anHist[j] = anHist[i]) AND (anHist[j] > 0) THEN
                bDup := TRUE;
            END_IF;
        END_FOR;
        IF NOT bDup THEN
            nDistinct := nDistinct + 1;
        END_IF;
    END_IF;
END_FOR;

IF nFilled < 16 THEN
    RETURN;                                        (* 窗口未满，不给斜率 *)
END_IF;

(* 环内按时间顺序：最老在 nPos，最新在 nPos-1 *)
nFirst := 0;
nSecond := 0;
FOR i := 0 TO 7 DO
    nTmp := (nPos + i) MOD 16;
    IF anHist[nTmp] = nCode THEN
        nFirst := nFirst + 1;                      (* 前半段（较早） *)
    END_IF;
END_FOR;
FOR i := 8 TO 15 DO
    nTmp := (nPos + i) MOD 16;
    IF anHist[nTmp] = nCode THEN
        nSecond := nSecond + 1;                    (* 后半段（较近） *)
    END_IF;
END_FOR;

rSlope := INT_TO_REAL(nSecond - nFirst);
bTrendValid := TRUE;
bRising := nSecond > nFirst;

END_FUNCTION_BLOCK
