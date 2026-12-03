(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessRackCurrentShare
 * 类型 (Type)           : FC（储能：并联簇电流分配期望值与环流失配判定）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·储能
 * 功能 (Function)       : 多簇直接并联时，电流按各簇内阻的倒数分配——这是物理事实，
 *                         不是控制能改的。现场"某一簇总是先到保护"往往不是 BMS 故障，
 *                         而是该簇内阻偏大（接插件氧化、单体内阻离散、线缆偏长），
 *                         于是长期少担电流、SOC 越跑越偏，最后在充电末端反被大电流
 *                         灌入（环流）。本件按内阻反比算"应得份额"，与实测份额比，
 *                         输出偏差率与最差簇号，用于定位"哪一簇在偷懒/在硬扛"。
 *                         现场价值：把"簇间不均衡"从结果现象倒推到具体簇与具体原因。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据基尔霍夫电流定律与并联支路
 *                         电流按阻值反比分配、GB/T 36276 簇间一致性要求独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : aCurrent 为充电为正、放电为负的同一约定（总量与份额同号，
 *                         偏差率用绝对值比较）。aRMilliOhm 必须 > 0，否则该簇剔除
 *                         并计入 nSkipped。偏差率 = |实测份额 − 期望份额| / 期望份额。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aCurrent   : ARRAY[0..7] OF REAL ｜ 各簇实测电流（A，充电为正）
// [IN   ] aRMilliOhm : ARRAY[0..7] OF REAL ｜ 各簇直流内阻（mΩ，含线缆与接插件）
// [IN   ] nCount     : INT   ｜ 簇数量 1~8
// [IN   ] rAlarmPct  : REAL ｜ 偏差率报警阈值（%），建议 20.0
// [OUT  ] rTotalA    : REAL ｜ 实测总电流（A）
// [OUT  ] aExpectPct : ARRAY[0..7] OF REAL ｜ 各簇期望份额（%）
// [OUT  ] aActualPct : ARRAY[0..7] OF REAL ｜ 各簇实测份额（%）
// [OUT  ] aDevPct    : ARRAY[0..7] OF REAL ｜ 各簇偏差率（%）
// [OUT  ] nWorstRack : INT  ｜ 偏差最大簇号，−1 无
// [OUT  ] rWorstDevPct: REAL ｜ 最大偏差率（%）
// [OUT  ] nSkipped   : INT  ｜ 因内阻非法被剔除的簇数
// [OUT  ] bMismatch  : BOOL ｜ 存在超阈偏差
// [OUT  ] bValid     : BOOL ｜ 计算完成
// 调用示例 / usage: nRc := FC_DL_BessRackCurrentShare(aCurrent := aIRack,
//     aRMilliOhm := aRRack, nCount := 4, rAlarmPct := 20.0,
//     rTotalA => rTot, aExpectPct => aExp, aActualPct => aAct,
//     aDevPct => aDev, nWorstRack => nWorst, rWorstDevPct => rWorst,
//     nSkipped => nSkip, bMismatch => bMis, bValid => bOk);
//   IF bMis THEN 提示"第 nWorst 簇分流严重偏离，查接插件与内阻" END_IF
// 扫描周期 / scan:   纯函数；随簇汇总周期调用（200~1000ms），8 次循环
// 运行环境 / env:   IEC 61131-3 标准 ST；实数除法需防零（本件已判），
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_BessRackCurrentShare : INT
VAR_INPUT
    aCurrent   : ARRAY[0..7] OF REAL;
    aRMilliOhm : ARRAY[0..7] OF REAL;
    nCount     : INT;
    rAlarmPct  : REAL;
END_VAR
VAR_OUTPUT
    rTotalA      : REAL;
    aExpectPct   : ARRAY[0..7] OF REAL;
    aActualPct   : ARRAY[0..7] OF REAL;
    aDevPct      : ARRAY[0..7] OF REAL;
    nWorstRack   : INT;
    rWorstDevPct : REAL;
    nSkipped     : INT;
    bMismatch    : BOOL;
    bValid       : BOOL;
END_VAR
VAR
    i      : INT;
    rGSum  : REAL;      (* 电导合计，即 Σ1/R *)
    rAbsTot: REAL;
    rG     : REAL;
    rExp   : REAL;
    rAct   : REAL;
    rDev   : REAL;
END_VAR

FC_DL_BessRackCurrentShare := 0;
rTotalA := 0.0;
nWorstRack := -1;
rWorstDevPct := 0.0;
nSkipped := 0;
bMismatch := FALSE;
bValid := FALSE;
FOR i := 0 TO 7 DO
    aExpectPct[i] := 0.0;
    aActualPct[i] := 0.0;
    aDevPct[i] := 0.0;
END_FOR

IF (nCount < 1) OR (nCount > 8) THEN
    FC_DL_BessRackCurrentShare := 1;
    RETURN;
END_IF
IF rAlarmPct <= 0.0 THEN
    FC_DL_BessRackCurrentShare := 1;
    RETURN;
END_IF

(* 1) 总量与电导合计（内阻非法者剔除，不参与份额） *)
rGSum := 0.0;
FOR i := 0 TO nCount - 1 DO
    rTotalA := rTotalA + aCurrent[i];
    IF aRMilliOhm[i] > 0.0 THEN
        rGSum := rGSum + 1.0 / aRMilliOhm[i];
    ELSE
        nSkipped := nSkipped + 1;
    END_IF
END_FOR

IF rGSum <= 0.0 THEN
    FC_DL_BessRackCurrentShare := 2;
    RETURN;
END_IF

rAbsTot := ABS(rTotalA);

(* 2) 期望份额（内阻反比）与实测份额 *)
FOR i := 0 TO nCount - 1 DO
    IF aRMilliOhm[i] > 0.0 THEN
        rG := 1.0 / aRMilliOhm[i];
        rExp := rG / rGSum * 100.0;
        aExpectPct[i] := rExp;

        IF rAbsTot > 0.001 THEN
            rAct := ABS(aCurrent[i]) / rAbsTot * 100.0;
            aActualPct[i] := rAct;
            (* 3) 偏差率：期望为分母，期望极小（近 0）时跳过以免放大噪声 *)
            IF rExp > 0.5 THEN
                rDev := ABS(rAct - rExp) / rExp * 100.0;
                aDevPct[i] := rDev;
                IF rDev > rWorstDevPct THEN
                    rWorstDevPct := rDev;
                    nWorstRack := i;
                END_IF
            END_IF
        END_IF
    END_IF
END_FOR

IF rAbsTot <= 0.001 THEN
    (* 无电流时份额无意义：不判失配，避免停机期间误报 *)
    bMismatch := FALSE;
    bValid := TRUE;
    RETURN;
END_IF

bMismatch := (nWorstRack >= 0) AND (rWorstDevPct > rAlarmPct);
bValid := TRUE;

END_FUNCTION
