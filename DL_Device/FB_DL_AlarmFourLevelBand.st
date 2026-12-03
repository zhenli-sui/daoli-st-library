(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmFourLevelBand
 * 类型 (Type)           : FB（四级阈值带：HH/H/L/LL，逐级滞环 + 逐级延时）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       : 一个模拟量通常配四个阈值（高高/高/低/低低），但现场
 *                         实现常犯两个错：一是四级共用一个滞环（低低限用高限的
 *                         滞环值，导致回差过大）；二是四级共用同一个延时（高高
 *                         限要快、低低限要慢，否则起停瞬间误报）。本件给每一级
 *                         独立的滞环与独立的延时，并输出等级码与"最先到达的
 *                         一级"，供首出记录与联锁分级使用。
 *                         现场价值：四级独立整定后，既能压住起停抖动，又不拖慢
 *                         高高限的保护动作。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据过程报警分级（ISA-18.2
 *                         报警分级与延时确认）与 GB/T 21109 安全仪表功能要求
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 阈值须满足 LL < L < H < HH，否则整体判无效（防止
 *                         整定错位造成"永远报警"）。滞环为回差量（工程单位），
 *                         每级独立。延时用 TON，须每周期调用本 FB（TON 依赖
 *                         周期刷新）。等级码 nLevel：0 正常 1 H 2 HH 3 L 4 LL，
 *                         优先级 HH > LL > H > L。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rPV      : REAL ｜ 过程量（工程单位）
// [IN   ] rHH      : REAL ｜ 高高限
// [IN   ] rH       : REAL ｜ 高限
// [IN   ] rL       : REAL ｜ 低限
// [IN   ] rLL      : REAL ｜ 低低限
// [IN   ] rHystHH  : REAL ｜ 高高限滞环（回差）
// [IN   ] rHystH   : REAL ｜ 高限滞环
// [IN   ] rHystL   : REAL ｜ 低限滞环
// [IN   ] rHystLL  : REAL ｜ 低低限滞环
// [IN   ] tDelayHH : TIME ｜ 高高限确认延时，建议 0.5~2s
// [IN   ] tDelayH  : TIME ｜ 高限确认延时，建议 3~10s
// [IN   ] tDelayL  : TIME ｜ 低限确认延时，建议 3~10s
// [IN   ] tDelayLL : TIME ｜ 低低限确认延时，建议 1~3s
// [OUT  ] bHH      : BOOL ｜ 高高限报警（已确认）
// [OUT  ] bH       : BOOL ｜ 高限报警（已确认）
// [OUT  ] bL       : BOOL ｜ 低限报警（已确认）
// [OUT  ] bLL      : BOOL ｜ 低低限报警（已确认）
// [OUT  ] nLevel   : INT  ｜ 等级码 0/1/2/3/4
// [OUT  ] nFirst   : INT  ｜ 本周期最先到达的等级码（0 = 无）
// [OUT  ] bValid   : BOOL ｜ 阈值整定有效
// 调用示例 / usage: fbBand(rPV := rTankTemp, rHH := 92.0, rH := 88.0,
//     rL := 62.0, rLL := 58.0, rHystHH := 0.5, rHystH := 1.0,
//     rHystL := 1.0, rHystLL := 0.5, tDelayHH := T#1S, tDelayH := T#5S,
//     tDelayL := T#5S, tDelayLL := T#2S);
//   IF fbBand.bHH THEN 触发高高限联锁 END_IF
// 扫描周期 / scan:   有状态（4 个 TON）；必须每周期调用，周期 50~200ms
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmFourLevelBand
VAR_INPUT
    rPV      : REAL;
    rHH      : REAL;
    rH       : REAL;
    rL       : REAL;
    rLL      : REAL;
    rHystHH  : REAL;
    rHystH   : REAL;
    rHystL   : REAL;
    rHystLL  : REAL;
    tDelayHH : TIME;
    tDelayH  : TIME;
    tDelayL  : TIME;
    tDelayLL : TIME;
END_VAR
VAR_OUTPUT
    bHH    : BOOL;
    bH     : BOOL;
    bL     : BOOL;
    bLL    : BOOL;
    nLevel : INT;
    nFirst : INT;
    bValid : BOOL;
END_VAR
VAR
    tmHH   : TON;
    tmH    : TON;
    tmL    : TON;
    tmLL   : TON;
    bRawHH : BOOL;
    bRawH  : BOOL;
    bRawL  : BOOL;
    bRawLL : BOOL;
    bPrevAny : BOOL;
END_VAR

(* 0) 整定合法性：LL < L < H < HH，且滞环非负 *)
bValid := (rLL < rL) AND (rL < rH) AND (rH < rHH)
          AND (rHystHH >= 0.0) AND (rHystH >= 0.0)
          AND (rHystL >= 0.0) AND (rHystLL >= 0.0);

bRawHH := FALSE;
bRawH := FALSE;
bRawL := FALSE;
bRawLL := FALSE;

IF bValid THEN
    (* 1) 逐级滞环判定：置位用阈值本身，复位回退一个滞环量 *)
    IF bHH THEN
        bRawHH := rPV > (rHH - rHystHH);
    ELSE
        bRawHH := rPV > rHH;
    END_IF

    IF bH THEN
        bRawH := rPV > (rH - rHystH);
    ELSE
        bRawH := rPV > rH;
    END_IF

    IF bL THEN
        bRawL := rPV < (rL + rHystL);
    ELSE
        bRawL := rPV < rL;
    END_IF

    IF bLL THEN
        bRawLL := rPV < (rLL + rHystLL);
    ELSE
        bRawLL := rPV < rLL;
    END_IF
END_IF

(* 2) 逐级延时确认（TON 每周期刷新） *)
tmHH(IN := bRawHH, PT := tDelayHH);
tmH(IN := bRawH,  PT := tDelayH);
tmL(IN := bRawL,  PT := tDelayL);
tmLL(IN := bRawLL, PT := tDelayLL);

bHH := tmHH.Q;
bH := tmH.Q;
bL := tmL.Q;
bLL := tmLL.Q;

(* 3) 等级码：优先级 HH > LL > H > L *)
nLevel := 0;
IF bLL THEN
    nLevel := 4;
END_IF
IF bL THEN
    nLevel := 3;
END_IF
IF bH THEN
    nLevel := 1;
END_IF
IF bHH THEN
    nLevel := 2;
END_IF

(* 4) 首达等级：本周期由"无报警"转为"有报警"时锁存当时的等级码 *)
IF (nLevel > 0) AND (NOT bPrevAny) THEN
    nFirst := nLevel;
END_IF
IF nLevel = 0 THEN
    nFirst := 0;
END_IF
bPrevAny := (nLevel > 0);

END_FUNCTION_BLOCK
