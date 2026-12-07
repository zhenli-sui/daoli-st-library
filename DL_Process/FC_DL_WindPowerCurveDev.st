(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindPowerCurveDev
 * 类型 (Type)           : FC（风电：功率曲线偏差与欠发判定）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       : 判断机组"是否欠发"必须按风速分箱比，直接比总发电量
 *                         没有意义（风况不同）。本件用给定的分箱参考功率曲线
 *                         （保证功率曲线，通常来自厂家或实测统计），按当前
 *                         10min 平均风速插值出参考功率，与实测功率比，得到
 *                         偏差率；只在 3~25 m/s 的有效区间内给结论（切出/限
 *                         功率/停机段不判），并区分"欠发"与"超发"（超发多为
 *                         风速仪偏高或功率测量偏置，同样要报）。
 *                         现场价值：把"这台机是不是有问题"从月度报表拉到实时
 *                         监督，且结论可直接接工单。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61400-12-1 功率特性
 *                         测量与分箱评价方法独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 分箱风速数组升序（长度 nBin），参考功率 kW 同长；
 *                         风速落在箱间线性插值，超出末箱按末值（额定段）。
 *                         有效区间由 rWsMin/rWsMax 给定，区间外不判欠发。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rWs10min   : REAL ｜ 10min 平均风速（m/s）
// [IN   ] rPowerKw   : REAL ｜ 实测有功功率（kW）
// [IN   ] aWsBin     : ARRAY[0..15] OF REAL ｜ 分箱风速（升序，m/s）
// [IN   ] aPwrRef    : ARRAY[0..15] OF REAL ｜ 对应参考功率（kW）
// [IN   ] nBin       : INT  ｜ 箱数 3~16
// [IN   ] rDevTol    : REAL ｜ 偏差容限（%），建议 12
// [IN   ] rWsMin     : REAL ｜ 有效区间下限（m/s），建议 3
// [IN   ] rWsMax     : REAL ｜ 有效区间上限（m/s），建议 25
// [OUT  ] rPwrRefKw  : REAL ｜ 插值参考功率（kW）
// [OUT  ] rDevPct    : REAL ｜ 偏差率（%，正=实测高于参考）
// [OUT  ] nBinIdx    : INT  ｜ 落入箱号（0 基）
// [OUT  ] bInRange   : BOOL ｜ 在有效评价区间
// [OUT  ] bUnder     : BOOL ｜ 欠发（偏差 < −容限）
// [OUT  ] bOver      : BOOL ｜ 超发（偏差 > +容限）
// [OUT  ] bValid     : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_WindPowerCurveDev(rWs10min := 8.4,
//     rPowerKw := 1420.0, aWsBin := aWs, aPwrRef := aPw, nBin := 12,
//     rDevTol := 12.0, rWsMin := 3.0, rWsMax := 25.0,
//     rPwrRefKw => rRef, rDevPct => rDev, nBinIdx => nIdx,
//     bInRange => bIn, bUnder => bU, bOver => bO, bValid => bOk);
// 扫描周期 / scan:   纯函数；按 10min 统计周期结算，也可 1s 跟随滑动均值
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_WindPowerCurveDev : INT
VAR_INPUT
    rWs10min : REAL;
    rPowerKw : REAL;
    aWsBin   : ARRAY[0..15] OF REAL;
    aPwrRef  : ARRAY[0..15] OF REAL;
    nBin     : INT;
    rDevTol  : REAL;
    rWsMin   : REAL;
    rWsMax   : REAL;
END_VAR
VAR_OUTPUT
    rPwrRefKw : REAL;
    rDevPct   : REAL;
    nBinIdx   : INT;
    bInRange  : BOOL;
    bUnder    : BOOL;
    bOver     : BOOL;
    bValid    : BOOL;
END_VAR
VAR
    i     : INT;
    rFrac : REAL;
    rSpan : REAL;
    bAsc  : BOOL;
END_VAR

FC_DL_WindPowerCurveDev := 0;
rPwrRefKw := 0.0;
rDevPct := 0.0;
nBinIdx := -1;
bInRange := FALSE;
bUnder := FALSE;
bOver := FALSE;
bValid := FALSE;

bAsc := TRUE;
IF nBin >= 2 THEN
    FOR i := 0 TO nBin - 2 DO
        IF aWsBin[i + 1] <= aWsBin[i] THEN
            bAsc := FALSE;
        END_IF
    END_FOR
END_IF

IF (nBin >= 3) AND (nBin <= 16) AND (rWs10min >= 0.0) AND bAsc
   AND (rDevTol > 0.0) THEN

    (* 1) 定位箱号；超出末箱按末箱额定 *)
    nBinIdx := 0;
    FOR i := 0 TO nBin - 2 DO
        IF rWs10min >= aWsBin[i] THEN
            nBinIdx := i;
        END_IF
    END_FOR

    (* 2) 线性插值参考功率 *)
    IF rWs10min >= aWsBin[nBin - 1] THEN
        rPwrRefKw := aPwrRef[nBin - 1];
    ELSE
        rSpan := aWsBin[nBinIdx + 1] - aWsBin[nBinIdx];
        IF rSpan > 0.0001 THEN
            rFrac := (rWs10min - aWsBin[nBinIdx]) / rSpan;
            IF rFrac < 0.0 THEN
                rFrac := 0.0;
            END_IF
            IF rFrac > 1.0 THEN
                rFrac := 1.0;
            END_IF
            rPwrRefKw := aPwrRef[nBinIdx]
                         + rFrac * (aPwrRef[nBinIdx + 1] - aPwrRef[nBinIdx]);
        ELSE
            rPwrRefKw := aPwrRef[nBinIdx];
        END_IF
    END_IF
    bValid := TRUE;

    (* 3) 有效区间内才评价偏差 *)
    IF (rWs10min >= rWsMin) AND (rWs10min <= rWsMax) AND (rPwrRefKw > 1.0) THEN
        bInRange := TRUE;
        rDevPct := (rPowerKw - rPwrRefKw) / rPwrRefKw * 100.0;
        IF rDevPct < (0.0 - rDevTol) THEN
            bUnder := TRUE;
        END_IF
        IF rDevPct > rDevTol THEN
            bOver := TRUE;
        END_IF
    END_IF
ELSE
    FC_DL_WindPowerCurveDev := 1;
END_IF

END_FUNCTION
