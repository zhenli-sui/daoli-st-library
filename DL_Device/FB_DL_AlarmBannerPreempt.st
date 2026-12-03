(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmBannerPreempt
 * 类型 (Type)           : FB（单横幅显示仲裁 / 抢占）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 多报警竞争同一块显示区（顶栏横幅、塔灯、短信口）时的仲裁。
 *                         HMI 只有一个「最重要的那条」位置，若按到达顺序显示，一条
 *                         低级报警就能把紧急停机提示挤掉。本件按优先级占位：同级不抢占
 *                         （否则两条同级报警会互相刷新，人根本看不清），只有更高等级
 *                         才抢占，且记录抢占次数用于评估优先级配置是否合理。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 §7 报警优先级与 §10
 *                         显示呈现要求、ISA-18.2 关于同级不抢占的呈现准则独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : abPrio 取 0..4，0 表示该路当前无报警；占位保持到该路消失或
 *                         被更高优先级抢占。abPrio 相同的更晚到达者不抢占（nPreemptCnt
 *                         只统计严格更高优先级的抢占）。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn        : BOOL ｜ 使能；FALSE 时清空占位
// [IN   ] abPrio     : ARRAY[0..7] OF INT ｜ 各路当前优先级 0..4（0=无报警）
// [IN   ] anSeq      : ARRAY[0..7] OF INT ｜ 各路到达序号（越大越新）
// [IN   ] bClrCnt    : BOOL ｜ 上升沿清零抢占计数
// [OUT  ] nShownIdx  : INT ｜ 当前占位通道号，-1 表示空
// [OUT  ] nShownPrio : INT ｜ 占位优先级
// [OUT  ] bPreempted : BOOL ｜ 本周期发生抢占（脉冲）
// [OUT  ] nPreemptCnt: INT ｜ 累计抢占次数
// [OUT  ] nWaiting   : INT ｜ 当前被压住的报警条数
// 计算口径 / formula: 抢占条件 newPrio > shownPrio；空位时取优先级最高者，同级取序号小者
// 调用示例 / usage: fbBn(bEn := TRUE, abPrio := anPrio, anSeq := anSeqNo);
//   IF fbBn.nShownIdx >= 0 THEN 横幅显示第 fbBn.nShownIdx 条 END_IF
// 扫描周期 / scan:   每周期调用；占位状态跨周期保持
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmBannerPreempt
VAR_INPUT
    bEn     : BOOL;
    abPrio  : ARRAY[0..7] OF INT;
    anSeq   : ARRAY[0..7] OF INT;
    bClrCnt : BOOL;
END_VAR
VAR_OUTPUT
    nShownIdx   : INT;
    nShownPrio  : INT;
    bPreempted  : BOOL;
    nPreemptCnt : INT;
    nWaiting    : INT;
END_VAR
VAR
    i        : INT;
    bFirst   : BOOL;
    bPrevClr : BOOL;
    nBest    : INT;
    nBestP   : INT;
    nBestS   : INT;
    nCurP    : INT;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    bPrevClr := bClrCnt;
    nShownIdx := -1;
    nShownPrio := 0;
    nPreemptCnt := 0;
    bPreempted := FALSE;
    nWaiting := 0;
END_IF;

bPreempted := FALSE;

IF bClrCnt AND NOT bPrevClr THEN
    nPreemptCnt := 0;
END_IF;
bPrevClr := bClrCnt;

IF NOT bEn THEN
    nShownIdx := -1;
    nShownPrio := 0;
    nWaiting := 0;
    RETURN;
END_IF;

(* 占位通道若已消失，立即释放 *)
IF nShownIdx >= 0 THEN
    IF (nShownIdx > 7) OR (abPrio[nShownIdx] <= 0) THEN
        nShownIdx := -1;
        nShownPrio := 0;
    END_IF;
END_IF;

(* 找当前最高优先级（同级取序号更早的，避免同级刷新） *)
nBest := -1;
nBestP := 0;
nBestS := 0;
FOR i := 0 TO 7 DO
    IF abPrio[i] > nBestP THEN
        nBest := i;
        nBestP := abPrio[i];
        nBestS := anSeq[i];
    ELSIF (abPrio[i] = nBestP) AND (nBest >= 0) THEN
        IF anSeq[i] < nBestS THEN
            nBest := i;
            nBestS := anSeq[i];
        END_IF;
    END_IF;
END_FOR;

(* 选择：空位直接占；否则仅严格更高优先级可抢占 *)
IF nBest >= 0 THEN
    nCurP := abPrio[nBest];
    IF nShownIdx < 0 THEN
        nShownIdx := nBest;
        nShownPrio := nCurP;
    ELSIF nCurP > nShownPrio THEN
        nShownIdx := nBest;
        nShownPrio := nCurP;
        bPreempted := TRUE;
        IF nPreemptCnt < 32000 THEN
            nPreemptCnt := nPreemptCnt + 1;
        END_IF;
    END_IF;
END_IF;

(* 被压住的条数 *)
nWaiting := 0;
FOR i := 0 TO 7 DO
    IF (abPrio[i] > 0) AND (i <> nShownIdx) THEN
        nWaiting := nWaiting + 1;
    END_IF;
END_FOR;

END_FUNCTION_BLOCK
