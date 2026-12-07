(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmSoeRecorder
 * 类型 (Type)           : FB（16 深度环形缓冲，跨周期保持）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 报警顺序事件（SOE）记录：按发生顺序保存故障码与其时间戳，深度
 *                         16，写满后覆盖最旧一条。用于事后区分「谁先跳」——首出故障
 *                         分析的核心证据，也是与上位机事件列表对账的本地底账。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 第 10 章「报警记录的
 *                         顺序与时间戳」要求、IEEE C37.111（COMTRADE）对事件序列记
 *                         录的通行做法，以及 IEC 61131-3 第 3 版数组环形索引语义；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         时间戳由调用方传入（各平台取时函数不同名），本块不绑定任何
 *                         取时 API，因此跨平台无需改码。
 * 接口约定 (Contract)   : 时间戳 tStamp 必须由调用方在同一扫描内取好传入（例如平台取时
 *                         函数或 NTP 同步后的系统时基），本块不做取时，避免周期任务里
 *                         多次取时造成同批事件时间戳错位。记录深度固定 16，超过即覆盖
 *                         最旧并置 bWrapped=TRUE，本块不丢事件但只保留最近 16 条。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn     : BOOL  ｜ 使能；FALSE 时停止记录（不清已有记录）
// [IN   ] bEvent  : BOOL  ｜ 事件脉冲；仅在上升沿记录一次，长 TRUE 不重复记
// [IN   ] nCode   : INT   ｜ 事件/故障码（与报警码字典同一编号体系）
// [IN   ] tStamp  : TIME  ｜ 事件时间戳，由调用方在同一扫描内取自平台时基
// [IN   ] bClear  : BOOL  ｜ 清空缓冲（上升沿生效）
// [OUT  ] nCount  : INT   ｜ 当前有效记录数，0..16
// [OUT  ] bFull   : BOOL  ｜ TRUE = 已写满 16 条（此后为覆盖模式）
// [OUT  ] bNew     : BOOL ｜ TRUE = 本扫描写入了一条新记录（供上位机增量读取）
// [OUT  ] nFirstCode : INT ｜ 最早一条的故障码；无记录时为 -1
// [OUT  ] tFirstTime : TIME ｜ 最早一条的时间戳
// [OUT  ] nLastCode  : INT ｜ 最近一条的故障码；无记录时为 -1
// 存储结构 / layout: aCode[0..15] / aTime[0..15] 环形，nWr 为下一写入位；
//   未写满时最早记录固定在索引 0，写满后最早记录为 nWr（即被覆盖位）
// 调用示例 / usage: fbSoe(bEn := TRUE, bEvent := bFaultPulse, nCode := nFaultCode,
//   tStamp := tNow, bClear := bClearBtn); nOldest := fbSoe.nFirstCode;
// 扫描周期 / scan:  每扫描调用一次；事件为边沿触发，故扫描周期决定最小可分辨事件间隔
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmSoeRecorder
VAR_INPUT
    bEn    : BOOL;
    bEvent : BOOL;
    nCode  : INT;
    tStamp : TIME;
    bClear : BOOL;
END_VAR
VAR_OUTPUT
    nCount     : INT;
    bFull      : BOOL;
    bNew       : BOOL;
    nFirstCode : INT;
    tFirstTime : TIME;
    nLastCode  : INT;
END_VAR
VAR
    aCode   : ARRAY[0..15] OF INT;
    aTime   : ARRAY[0..15] OF TIME;
    nWr     : INT;
    nFill   : INT;
    bPrev   : BOOL;
    bPrevClr : BOOL;
    i       : INT;
    nOldest : INT;
END_VAR

bNew := FALSE;

IF bClear AND (NOT bPrevClr) THEN
    FOR i := 0 TO 15 DO
        aCode[i] := 0;
        aTime[i] := T#0S;
    END_FOR;
    nWr := 0;
    nFill := 0;
END_IF;
bPrevClr := bClear;

IF bEn AND bEvent AND (NOT bPrev) THEN
    aCode[nWr] := nCode;
    aTime[nWr] := tStamp;
    nWr := (nWr + 1) MOD 16;
    IF nFill < 16 THEN
        nFill := nFill + 1;
    END_IF;
    bNew := TRUE;
END_IF;
bPrev := bEvent;

nCount := nFill;
IF nFill >= 16 THEN
    bFull := TRUE;
    nOldest := nWr;                              (* 写满后，最早一条即将被覆盖的位 *)
ELSE
    bFull := FALSE;
    nOldest := 0;
END_IF;

IF nFill = 0 THEN
    nFirstCode := -1;
    tFirstTime := T#0S;
    nLastCode := -1;
ELSE
    nFirstCode := aCode[nOldest];
    tFirstTime := aTime[nOldest];
    IF nWr = 0 THEN
        nLastCode := aCode[15];
    ELSE
        nLastCode := aCode[nWr - 1];
    END_IF;
END_IF;

END_FUNCTION_BLOCK
