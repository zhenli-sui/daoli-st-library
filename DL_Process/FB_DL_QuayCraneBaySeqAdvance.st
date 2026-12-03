(*==============================================================================
 * 组件名称 (Component)  : FB_DL_QuayCraneBaySeqAdvance
 * 类型 (Type)           : FB（港口：船贝位作业顺序推进与跳贝检测）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口集装箱码头
 * 功能 (Function)       : 一条船按配载图分贝位作业，顺序推进靠"完成一个贝位"的
 *                         信号（吊具计数或司机确认）。现场两个问题：① 顺着顺序
 *                         推进时会漏贝（司机直接跳到下一个能看到箱的贝位），事后
 *                         才发现某贝整贝未卸，船期与配载全乱；② 反向作业（从船头
 *                         往船尾退）时步长为负，代码里若写死 +1 就会越界。本件按
 *                         有符号步长推进，并在每次推进时把"期望贝位"和"实际到位
 *                         贝位"比对，不一致即置跳贝标志，同时给出剩余贝位数与完成
 *                         判据，便于船控界面显示进度条。
 *                         现场价值：漏贝当场暴露，不必等配载核对才发现。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据集装箱码头配载（bay plan）
 *                         顺序作业与船期管理惯例、贝位编号规则独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : nStep 为有符号步长（+1 顺贝、−1 逆贝，允许跳贝作业时
 *                         传 ±2）。bEnable 上升沿重置序列；bSkipDetected 只在本
 *                         周期置位（脉冲），需上层自行保持。允许 nFromBay = nToBay
 *                         （单贝作业），此时下一次推进即完成。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable      : BOOL ｜ 作业使能（上升沿重置序列）
// [IN   ] nFromBay     : INT   ｜ 起始贝位
// [IN   ] nToBay       : INT   ｜ 结束贝位（含）
// [IN   ] nStep        : INT   ｜ 有符号步长，+1/−1/±2
// [IN   ] bMoveDone    : BOOL  ｜ 当前贝位完成（上升沿推进）
// [IN   ] nActualBay   : INT   ｜ 实际到位的贝位（来自定位/司机输入）
// [OUT  ] nSeqBay      : INT   ｜ 序列当前贝位
// [OUT  ] nDoneCount   : INT   ｜ 已完成贝位数
// [OUT  ] nRemainCount : INT   ｜ 剩余贝位数
// [OUT  ] bSkipDetected: BOOL  ｜ 本周期检出跳贝（脉冲）
// [OUT  ] bComplete    : BOOL  ｜ 序列完成
// [OUT  ] bValid       : BOOL  ｜ 参数合法
// 调用示例 / usage: fbBay(bEnable := bWork, nFromBay := 12, nToBay := 30,
//     nStep := 1, bMoveDone := bBayDone, nActualBay := nEncoderBay);
//   IF fbBay.bSkipDetected THEN 提示"实际贝位与计划不符，请核对配载" END_IF
// 扫描周期 / scan:   有状态（上升沿记忆 + 序列）；每周期调用，周期 100~500ms
// 运行环境 / env:   IEC 61131-3 标准 ST；仅整数运算与比较，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_QuayCraneBaySeqAdvance
VAR_INPUT
    bEnable    : BOOL;
    nFromBay   : INT;
    nToBay     : INT;
    nStep      : INT;
    bMoveDone  : BOOL;
    nActualBay : INT;
END_VAR
VAR_OUTPUT
    nSeqBay       : INT;
    nDoneCount    : INT;
    nRemainCount  : INT;
    bSkipDetected : BOOL;
    bComplete     : BOOL;
    bValid        : BOOL;
END_VAR
VAR
    bEnablePrev : BOOL;
    bDonePrev   : BOOL;
    nNextBay    : INT;
    nTotal      : INT;
END_VAR

bValid := (nStep <> 0) AND (nToBay >= 0) AND (nFromBay >= 0);
bSkipDetected := FALSE;
bComplete := FALSE;

IF NOT bValid THEN
    nSeqBay := 0;
    nDoneCount := 0;
    nRemainCount := 0;
    RETURN;
END_IF

(* 1) 使能上升沿：重置序列 *)
IF bEnable AND NOT bEnablePrev THEN
    nSeqBay := nFromBay;
    nDoneCount := 0;
    bDonePrev := bMoveDone;
    bEnablePrev := bEnable;
    (* 总贝位数按步长折算 *)
    nTotal := (nToBay - nFromBay) / nStep + 1;
    IF nTotal < 1 THEN
        nTotal := 1;
    END_IF
    nRemainCount := nTotal;
    RETURN;
END_IF
bEnablePrev := bEnable;

IF NOT bEnable THEN
    nSeqBay := nFromBay;
    nDoneCount := 0;
    nRemainCount := 0;
    bDonePrev := bMoveDone;
    RETURN;
END_IF

(* 2) 注意：nSeqBay = nToBay 时尚未完成——终点贝位本身还要作业一次，
      必须等到该贝位的完成信号才移出。完成只在下面的推进段判定。 *)

(* 3) 推进：完成信号上升沿才动，避免长信号连续跳贝 *)
IF bMoveDone AND NOT bDonePrev THEN
    nDoneCount := nDoneCount + 1;
    nNextBay := nSeqBay + nStep;
    (* 4) 跳贝检测：实际到位与期望不一致 *)
    IF nActualBay <> nNextBay THEN
        bSkipDetected := TRUE;
    END_IF
    nSeqBay := nNextBay;
    IF ((nStep > 0) AND (nSeqBay > nToBay)) OR ((nStep < 0) AND (nSeqBay < nToBay)) THEN
        nSeqBay := nToBay;
        bComplete := TRUE;
        nRemainCount := 0;
    END_IF
END_IF
bDonePrev := bMoveDone;

(* 5) 剩余：按方向折算，负数归零 *)
IF nStep > 0 THEN
    nRemainCount := (nToBay - nSeqBay) / nStep;
ELSE
    nRemainCount := (nSeqBay - nToBay) / (0 - nStep);
END_IF
IF nRemainCount < 0 THEN
    nRemainCount := 0;
END_IF

END_FUNCTION_BLOCK
