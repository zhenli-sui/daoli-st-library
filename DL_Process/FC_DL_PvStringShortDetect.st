(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvStringShortDetect
 * 类型 (Type)           : FC（光伏组串短路与反灌判定）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏
 * 功能 (Function)       : 组串短路（电缆绝缘破损对地、汇流箱内短接）表现为
 *                         "电压被拉塌、电流却还在流"；夜间或某串电压异常低时，
 *                         其余组串会向它反灌（电流为负），这是烧组串的主因。
 *                         本件用"电压占比 + 电流占比"两个相对量判短路，用
 *                         电流符号判反灌，并要求与同组平均做对比，避免把低
 *                         辐照整组当成短路。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NB/T 32004（组串反灌
 *                         保护与直流侧故障监测）与 GB/T 19964 直流侧保护要求
 *                         独立实现；未引用任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 短路判据 V < 60%·Voc 且 I > 50%·Isc；反灌判据 I < 0
 *                         且 |I| > 2%·Isc（滤掉零点噪声）。rAvgCurrent 为同组
 *                         平均电流，用于排除整组低辐照。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCurrent    : REAL ｜ 本组串电流（A，负值表示反灌）
// [IN   ] rVoltage    : REAL ｜ 本组串电压（V）
// [IN   ] rVocRef     : REAL ｜ 参考开路电压（V）
// [IN   ] rIscRef     : REAL ｜ 参考短路电流（A）
// [IN   ] rAvgCurrent : REAL ｜ 同组其他组串平均电流（A），用于归一
// [OUT  ] bShort      : BOOL ｜ 判为短路
// [OUT  ] bReverse    : BOOL ｜ 判为反灌（电流为负且超噪声门限）
// [OUT  ] rCurrentRatio : REAL ｜ 本串电流 / 同组平均（无平均时给 0）
// [OUT  ] bValid      : BOOL ｜ 入参可用于判定
// 调用示例 / usage: FC_DL_PvStringShortDetect(rCurrent := rI, rVoltage := rV,
//   rVocRef := rVoc, rIscRef := rIsc, rAvgCurrent := rAvg,
//   bShort => bShort, bReverse => bRev, rCurrentRatio => rRatio, bValid => bOk);
//   IF bRev THEN 立即断开该支路熔断器并报"组串反灌" END_IF
// 扫描周期 / scan:   纯函数；随组串采样（1~5s）调用；反灌判据响应应 ≤1 个采样周期
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvStringShortDetect : INT
VAR_INPUT
    rCurrent    : REAL;
    rVoltage    : REAL;
    rVocRef     : REAL;
    rIscRef     : REAL;
    rAvgCurrent : REAL;
END_VAR
VAR_OUTPUT
    bShort        : BOOL;
    bReverse      : BOOL;
    rCurrentRatio : REAL;
    bValid        : BOOL;
END_VAR
VAR
    rVPct  : REAL;
    rIPct  : REAL;
    rNoise : REAL;
END_VAR

FC_DL_PvStringShortDetect := 0;
bShort := FALSE;
bReverse := FALSE;
rCurrentRatio := 0.0;
bValid := FALSE;

IF (rVocRef > 1.0) AND (rIscRef > 0.05) THEN
    bValid := TRUE;
    rVPct := rVoltage / rVocRef * 100.0;
    rIPct := rCurrent / rIscRef * 100.0;
    rNoise := rIscRef * 0.02;

    (* 反灌：电流为负且超过噪声门限。这条必须先判，短路判据不覆盖负电流 *)
    IF (rCurrent < 0.0) AND (ABS(rCurrent) > rNoise) THEN
        bReverse := TRUE;
    END_IF

    IF rAvgCurrent > 0.05 THEN
        rCurrentRatio := rCurrent / rAvgCurrent;
    ELSE
        rCurrentRatio := 0.0;
    END_IF

    (* 短路：电压被拉塌但电流仍在流，且不是整组低辐照（用同组平均归一） *)
    IF (rVPct < 60.0) AND (rIPct > 50.0) THEN
        IF (rAvgCurrent <= 0.05) OR (rCurrentRatio > 0.5) THEN
            bShort := TRUE;
        END_IF
    END_IF
ELSE
    bValid := FALSE;
END_IF

END_FUNCTION
