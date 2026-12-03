(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmFirstOutLatch
 * 类型 (Type)           : FB（边沿捕获 + 锁存，跨周期保持）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 首出故障捕获：8 路信号里第一个出现上升沿的那一路被锁存为「首出」，
 *                         后续再来的故障不覆盖；同时输出累计出现过的通道位图。停机后
 *                         查「到底是谁先动」靠的就是这条，避免只看到最后一串连锁报警。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 第 10 章「首出（first-out）
 *                         指示与事件顺序」要求、NFPA 79 对停機原因指示的通行做法，以及
 *                         IEC 61131-3 第 3 版边沿检测与位串语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         边沿用「上周期快照」实现，不依赖 R_TRIG 实例，零厂商方言。
 * 接口约定 (Contract)   : 仅在 bEn=TRUE 时捕获；bEn 断开期间到来的故障不记（检修旁路语义）。
 *                         bReset 上升沿清锁存与位图后，下一个扫描即可捕获新的首出。
 *                         首出判定以扫描周期为分辨率，同周期内多路同时上升视为「同时发生」，
 *                         按索引小者优先并置 bSimultaneous=TRUE 提示上位机。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn     : BOOL ｜ 使能捕获；FALSE 时忽略一切上升沿（不清已有锁存）
// [IN   ] aIn     : ARRAY[0..7] OF BOOL ｜ 8 路故障/跳闸信号（TRUE = 已动作）
// [IN   ] aCode   : ARRAY[0..7] OF INT   ｜ 与通道对应的故障码
// [IN   ] bReset  : BOOL ｜ 上升沿清锁存与位图（操作员确认后手动复位）
// [OUT  ] nFirstIdx : INT ｜ 首出通道索引 0..7；-1 = 尚未捕获
// [OUT  ] nFirstCode : INT ｜ 首出通道故障码；-1 = 尚未捕获
// [OUT  ] wSeenMask : WORD ｜ bit0..7 对应通道「自复位以来是否出现过」
// [OUT  ] bValid    : BOOL ｜ TRUE = nFirstIdx 可用
// [OUT  ] bSimultaneous : BOOL ｜ TRUE = 首出捕获时存在同周期多路上升（需人工判定真首出）
// 调用示例 / usage: fbFO(bEn := TRUE, aIn := aTrip, aCode := aTripCode, bReset := bAckBtn);
//   IF fbFO.bValid THEN sFirst := CONCAT('首出: ', INT_TO_STRING(fbFO.nFirstCode)); END_IF;
// 扫描周期 / scan:  每扫描调用一次；首出分辨率为一个扫描周期，要求 ≤ 100ms 以保证顺序可信
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmFirstOutLatch
VAR_INPUT
    bEn    : BOOL;
    aIn    : ARRAY[0..7] OF BOOL;
    aCode  : ARRAY[0..7] OF INT;
    bReset : BOOL;
END_VAR
VAR_OUTPUT
    nFirstIdx      : INT;
    nFirstCode     : INT;
    wSeenMask      : WORD;
    bValid         : BOOL;
    bSimultaneous  : BOOL;
END_VAR
VAR
    aPrev    : ARRAY[0..7] OF BOOL;
    bLatched : BOOL;
    bPrevRst : BOOL;
    i        : INT;
    nRise    : INT;
    wMask    : WORD;
    wBit     : WORD;
    dwBit    : DWORD;
    dwOne    : DWORD;
END_VAR

IF bReset AND (NOT bPrevRst) THEN
    bLatched := FALSE;
    nFirstIdx := -1;
    nFirstCode := -1;
    wSeenMask := 16#0000;
    bSimultaneous := FALSE;
    FOR i := 0 TO 7 DO
        aPrev[i] := aIn[i];
    END_FOR;
    bPrevRst := bReset;
    bValid := FALSE;
    RETURN;
END_IF;
bPrevRst := bReset;

dwOne := 16#00000001;
wMask := wSeenMask;
nRise := 0;

IF bEn THEN
    FOR i := 0 TO 7 DO
        IF aIn[i] THEN
            dwBit := SHL(dwOne, i);
            wBit := DWORD_TO_WORD(dwBit);
            wMask := wMask OR wBit;
            IF (NOT aPrev[i]) THEN
                nRise := nRise + 1;
                IF NOT bLatched THEN
                    bLatched := TRUE;
                    nFirstIdx := i;
                    nFirstCode := aCode[i];
                    IF nRise > 1 THEN
                        bSimultaneous := TRUE;
                    END_IF;
                END_IF;
            END_IF;
        END_IF;
    END_FOR;
END_IF;

(* 同周期多路判定：本周期统计到的上升沿超过 1 路即为同时发生 *)
IF bLatched AND (nRise > 1) THEN
    bSimultaneous := TRUE;
END_IF;

wSeenMask := wMask;
FOR i := 0 TO 7 DO
    aPrev[i] := aIn[i];
END_FOR;

bValid := bLatched;

END_FUNCTION_BLOCK
