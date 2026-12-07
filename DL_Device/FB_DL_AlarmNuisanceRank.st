(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmNuisanceRank
 * 类型 (Type)           : FB（衰减计数 + 前三排序）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 滋扰报警排行：按窗口内出现次数排出前三名通道，并周期性衰减，
 *                         让「上周的老问题」不会永久占榜。治理报警系统的第一步永远是
 *                         先砍掉制造 80% 噪声的那两三个点；没有这个排序，操作工和工程师
 *                         只能凭印象猜，通常猜错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2 / IEC 62682 第 11 章
 *                         「滋扰报警（nuisance alarm）识别与 Top-N 分析」以及第 12 章
 *                         报警系统持续改进要求；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；选择排序在
 *                         8 元素上做，无递归、无动态数组。
 * 接口约定 (Contract)   : 计数按上升沿累加；每 nDecayScans 次调用整体减半（整数除法），
 *                         衰减周期即「关注窗口」；并列时按通道下标升序，保证结果稳定可复现。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn         : BOOL ｜ 使能
// [IN   ] aAlarm      : ARRAY[0..7] OF BOOL ｜ 8 个报警通道原始位
// [IN   ] nDecayScans : INT ｜ 衰减周期（调用次数），如 36000 = 1 h@100 ms
// [IN   ] bClear      : BOOL ｜ 清零统计
// [OUT  ] anTopIdx    : ARRAY[0..2] OF INT ｜ 前三名通道下标，-1 表示不足
// [OUT  ] anTopCnt    : ARRAY[0..2] OF INT ｜ 对应累计次数
// [OUT  ] bRankValid  : BOOL ｜ 至少有一个通道有计数
// 调用示例 / usage: fbNuis(bEn := TRUE, aAlarm := aAl, nDecayScans := 36000, bClear := FALSE);
//   IF fbNuis.anTopCnt[0] > 50 THEN sNote := 'Top nuisance: ch' + ...; END_IF
// 扫描周期 / scan:  必须定周期调用；衰减周期以调用次数计，改变任务周期需同步调整
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmNuisanceRank
VAR_INPUT
    bEn         : BOOL;
    aAlarm      : ARRAY[0..7] OF BOOL;
    nDecayScans : INT;
    bClear      : BOOL;
END_VAR
VAR_OUTPUT
    anTopIdx   : ARRAY[0..2] OF INT;
    anTopCnt   : ARRAY[0..2] OF INT;
    bRankValid : BOOL;
END_VAR
VAR
    anCnt    : ARRAY[0..7] OF INT;
    abPrev   : ARRAY[0..7] OF BOOL;
    anWork   : ARRAY[0..7] OF INT;
    nTick    : DINT;
    i        : INT;
    j        : INT;
    nTmp     : INT;
    bFirst   : BOOL;
END_VAR

bRankValid := FALSE;
anTopIdx[0] := -1;
anTopIdx[1] := -1;
anTopIdx[2] := -1;
anTopCnt[0] := 0;
anTopCnt[1] := 0;
anTopCnt[2] := 0;

IF NOT bEn THEN
    RETURN;
END_IF;

IF NOT bFirst THEN
    bFirst := TRUE;
    nTick := 0;
    FOR i := 0 TO 7 DO
        anCnt[i] := 0;
        abPrev[i] := aAlarm[i];
    END_FOR;
END_IF;

IF bClear THEN
    nTick := 0;
    FOR i := 0 TO 7 DO
        anCnt[i] := 0;
        abPrev[i] := aAlarm[i];
    END_FOR;
END_IF;

(* 上升沿计数 *)
FOR i := 0 TO 7 DO
    IF aAlarm[i] AND NOT abPrev[i] THEN
        anCnt[i] := anCnt[i] + 1;
    END_IF;
    abPrev[i] := aAlarm[i];
END_FOR;

(* 周期衰减：整体减半，老热点自然退榜 *)
nTick := nTick + 1;
IF (nDecayScans > 0) AND (nTick >= INT_TO_DINT(nDecayScans)) THEN
    nTick := 0;
    FOR i := 0 TO 7 DO
        anCnt[i] := anCnt[i] / 2;
    END_FOR;
END_IF;

(* 选择排序取前三（8 元素，直接插入排序到工作数组） *)
FOR i := 0 TO 7 DO
    anWork[i] := anCnt[i];
END_FOR;

FOR i := 0 TO 6 DO
    FOR j := i + 1 TO 7 DO
        IF anWork[j] > anWork[i] THEN
            nTmp := anWork[i];
            anWork[i] := anWork[j];
            anWork[j] := nTmp;
        END_IF;
    END_FOR;
END_FOR;

(* 按排序后计数回查通道下标（并列取小下标，先到先得） *)
FOR j := 0 TO 2 DO
    IF anWork[j] > 0 THEN
        FOR i := 0 TO 7 DO
            IF (anCnt[i] = anWork[j]) AND (anTopIdx[0] <> i) AND (anTopIdx[1] <> i) THEN
                anTopIdx[j] := i;
                anTopCnt[j] := anCnt[i];
                bRankValid := TRUE;
                EXIT;
            END_IF;
        END_FOR;
    END_IF;
END_FOR;

END_FUNCTION_BLOCK
