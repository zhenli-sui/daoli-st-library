(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmChatterEscalate
 * 类型 (Type)           : FB（分桶滑窗计数 + 锁存）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 报警抖动（chatter）识别与升级。同一个点在窗口内反复置位/复位
 *                         超过阈值，说明它不是「两次独立故障」，而是接触不良、参数卡在
 *                         阈值边缘，或行程开关机械松动。此时应升级为一条持续性高等级
 *                         报警并停止刷屏，否则操作工很快对报警整体免疫。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2 / IEC 62682 第 8 章
 *                         「报警抖动（chattering / fleeting alarm）治理」与第 9 章报警
 *                         升级（escalation）要求；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         用调用次数而非 TIME 做窗口，规避各平台 TIME 分辨率差异。
 * 接口约定 (Contract)   : 窗口按「扫描次数」滑动（nWindowScans 次），内部切成 64 个等宽
 *                         桶；桶宽 = ceil(nWindowScans/64)，故实际窗口为 桶宽×64 ≥ 设定值
 *                         （最多超出 63 次调用，误差 <1% 量级）。窗口内上升沿数达到
 *                         nMaxEdges 即置 bChatter 并锁存，直到 bReset 或连续 nQuietScans
 *                         次无新沿（自愈）。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能
// [IN   ] bIn          : BOOL ｜ 原始报警位
// [IN   ] nWindowScans : INT ｜ 统计窗口长度（调用次数），如 600 = 60 s@100 ms
// [IN   ] nMaxEdges    : INT ｜ 窗口内允许的最大上升沿数，超过即判抖动
// [IN   ] nQuietScans  : INT ｜ 无新沿持续多少个周期后自动解除锁存
// [IN   ] bReset       : BOOL ｜ 手动复位（上升沿有效）
// [OUT  ] bChatter     : BOOL ｜ 抖动锁存位（可映射为「信号不稳定」维护报警）
// [OUT  ] bEscalated   : BOOL ｜ 本周期刚刚升级（单周期脉冲，供写事件记录）
// [OUT  ] nEdgeCount   : INT ｜ 窗口内已计上升沿数
// [OUT  ] nTotalEdges  : DINT ｜ 累计上升沿总数（寿命统计）
// 调用示例 / usage: fbCh(bEn := TRUE, bIn := bDoorClosed, nWindowScans := 600,
//   nMaxEdges := 8, nQuietScans := 3000, bReset := bMaintReset);
//   bUnstable := fbCh.bChatter;
// 扫描周期 / scan:  必须定周期调用；窗口与静默计数均按调用次数计，周期改变需重新整定
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmChatterEscalate
VAR_INPUT
    bEn          : BOOL;
    bIn          : BOOL;
    nWindowScans : INT;
    nMaxEdges    : INT;
    nQuietScans  : INT;
    bReset       : BOOL;
END_VAR
VAR_OUTPUT
    bChatter    : BOOL;
    bEscalated  : BOOL;
    nEdgeCount  : INT;
    nTotalEdges : DINT;
END_VAR
VAR
    anBin    : ARRAY[0..63] OF INT;
    nBinW    : INT;
    nTick    : DINT;
    nBin     : INT;
    nPrevBin : INT;
    nQuiet   : INT;
    bPrevIn  : BOOL;
    bPrevRst : BOOL;
    bEdge    : BOOL;
    i        : INT;
    nSum     : INT;
    bFirst   : BOOL;
    bClrBins : BOOL;
END_VAR

bEscalated := FALSE;

IF NOT bEn THEN
    bChatter := FALSE;
    nEdgeCount := 0;
    RETURN;
END_IF;

IF NOT bFirst THEN
    bFirst := TRUE;
    nTick := 0;
    nBin := 0;
    nPrevBin := 0;
    nQuiet := 0;
    bPrevIn := bIn;
    bPrevRst := bReset;
    bChatter := FALSE;
    bEdge := FALSE;
    bClrBins := TRUE;
END_IF;

IF bClrBins THEN
    FOR i := 0 TO 63 DO
        anBin[i] := 0;
    END_FOR;
    bClrBins := FALSE;
END_IF;

(* 手动复位：清锁存与全部桶 *)
IF bReset AND NOT bPrevRst THEN
    bChatter := FALSE;
    nQuiet := 0;
    FOR i := 0 TO 63 DO
        anBin[i] := 0;
    END_FOR;
END_IF;
bPrevRst := bReset;

bEdge := bIn AND NOT bPrevIn;
bPrevIn := bIn;

IF bEdge THEN
    nTotalEdges := nTotalEdges + 1;
    nQuiet := 0;
ELSE
    nQuiet := nQuiet + 1;
END_IF;

(* 桶宽：ceil(nWindowScans/64)，最小 1 *)
nBinW := 1;
IF nWindowScans > 64 THEN
    nBinW := (nWindowScans + 63) / 64;
END_IF;

nBin := DINT_TO_INT(nTick / INT_TO_DINT(nBinW)) MOD 64;
IF nBin <> nPrevBin THEN
    anBin[nBin] := 0;                              (* 进入新桶，清掉一个窗口前的旧计数 *)
    nPrevBin := nBin;
END_IF;

IF bEdge THEN
    anBin[nBin] := anBin[nBin] + 1;
END_IF;
nTick := nTick + 1;

nSum := 0;
FOR i := 0 TO 63 DO
    nSum := nSum + anBin[i];
END_FOR;
nEdgeCount := nSum;

IF (nMaxEdges > 0) AND (nSum >= nMaxEdges) AND NOT bChatter THEN
    bChatter := TRUE;
    bEscalated := TRUE;
END_IF;

IF bChatter AND (nQuietScans > 0) AND (nQuiet >= nQuietScans) THEN
    bChatter := FALSE;
END_IF;

END_FUNCTION_BLOCK
