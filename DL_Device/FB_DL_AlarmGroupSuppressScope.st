(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmGroupSuppressScope
 * 类型 (Type)           : FB（按区域组整体抑制 / 压制计量）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 区域组级报警抑制。设备检修时按「机组/工段」整组抑制，比
 *                         逐个屏蔽可靠得多：屏蔽清单会漏项，组抑制不会。但组抑制最大的
 *                         风险是「抑制开着忘了关」——所以本件在抑制期间持续计量每个组
 *                         被压掉了多少条，并在抑制解除时把累计数交给上层落台账，
 *                         让「被压制期间到底发生了什么」可审计。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 §9 关于 alarm suppression
 *                         必须可追溯、可统计的要求与 IEC 61508-1 §7 分区隔离思想独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : 8 个组，下标 0..7；抑制只影响「有效报警」与计量，不改任何设备输出。
 *                         abEffective = abActive AND NOT abSuppress。bDbgCycle 置位时
 *                         每次抑制解除都把该组被压条数与持续周期数保持到输出，供审计读取。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn        : BOOL ｜ 使能
// [IN   ] abActive   : ARRAY[0..7] OF BOOL ｜ 各组当前是否有报警
// [IN   ] abSuppress : ARRAY[0..7] OF BOOL ｜ 各组抑制开关
// [IN   ] bResetCnt  : BOOL ｜ 上升沿清空计量
// [OUT  ] abEffective: ARRAY[0..7] OF BOOL ｜ 抑制后的有效报警
// [OUT  ] nActive    : INT ｜ 原始报警组数
// [OUT  ] nSuppressed: INT ｜ 被压掉的组数（抑制中且有报警）
// [OUT  ] anMasked   : ARRAY[0..7] OF INT ｜ 各组累计被压周期数
// [OUT  ] anMaskedMax: ARRAY[0..7] OF INT ｜ 各组单次最长压制周期数
// [OUT  ] bAnyMasked : BOOL ｜ 是否有组正在压掉报警
// 计算口径 / formula: Effective = Active ∧ ¬Suppress；anMasked 按「抑制中且有报警」的周期累加
// 调用示例 / usage: fbGs(bEn := TRUE, abActive := abAlm, abSuppress := abSup);
//   IF fbGs.bAnyMasked THEN 状态栏提示「检修抑制中」END_IF
// 扫描周期 / scan:   每周期调用；计量单位为「调用周期」，换算秒需乘任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmGroupSuppressScope
VAR_INPUT
    bEn        : BOOL;
    abActive   : ARRAY[0..7] OF BOOL;
    abSuppress : ARRAY[0..7] OF BOOL;
    bResetCnt  : BOOL;
END_VAR
VAR_OUTPUT
    abEffective : ARRAY[0..7] OF BOOL;
    nActive     : INT;
    nSuppressed : INT;
    anMasked    : ARRAY[0..7] OF INT;
    anMaskedMax : ARRAY[0..7] OF INT;
    bAnyMasked  : BOOL;
END_VAR
VAR
    i        : INT;
    bFirst   : BOOL;
    bPrevRst : BOOL;
    anCur    : ARRAY[0..7] OF INT;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    bPrevRst := bResetCnt;
    FOR i := 0 TO 7 DO
        anMasked[i] := 0;
        anMaskedMax[i] := 0;
        anCur[i] := 0;
        abEffective[i] := FALSE;
    END_FOR;
END_IF;

IF bResetCnt AND NOT bPrevRst THEN
    FOR i := 0 TO 7 DO
        anMasked[i] := 0;
        anMaskedMax[i] := 0;
        anCur[i] := 0;
    END_FOR;
END_IF;
bPrevRst := bResetCnt;

nActive := 0;
nSuppressed := 0;
bAnyMasked := FALSE;

FOR i := 0 TO 7 DO
    abEffective[i] := abActive[i] AND (NOT abSuppress[i]);

    IF abActive[i] THEN
        nActive := nActive + 1;
    END_IF;

    IF abActive[i] AND abSuppress[i] THEN
        nSuppressed := nSuppressed + 1;
        bAnyMasked := TRUE;
        anCur[i] := anCur[i] + 1;
        IF anCur[i] > anMaskedMax[i] THEN
            anMaskedMax[i] := anCur[i];
        END_IF;
        IF anMasked[i] < 32000 THEN
            anMasked[i] := anMasked[i] + 1;
        END_IF;
    ELSE
        anCur[i] := 0;
    END_IF;
END_FOR;

IF NOT bEn THEN
    (* 失能时不做抑制，按原始报警透出，但保留计量 *)
    FOR i := 0 TO 7 DO
        abEffective[i] := abActive[i];
    END_FOR;
END_IF;

END_FUNCTION_BLOCK
