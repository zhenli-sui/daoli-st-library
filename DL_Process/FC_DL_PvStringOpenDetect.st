(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvStringOpenDetect
 * 类型 (Type)           : FC（光伏组串开路判定）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏
 * 功能 (Function)       : 组串开路（熔断器熔断、接头脱落、电缆被剪）的特征是
 *                         "电流接近 0、但开路电压仍然建立"。本件同时看两个条件，
 *                         并要求有足够辐照才判，避免夜间和黎明把全站 0 电流
 *                         当开路。
 *                         现场价值：开路的组串电流为 0，但逆变器仍能正常工作，
 *                         往往几周没人发现，直接损失发电量；靠电压条件区分
 *                         "开路"与"被遮挡"（遮挡时电压会塌）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NB/T 32004（并网逆变器
 *                         技术规范：组串监测与保护）与 GB/T 19964 中组串电流/
 *                         电压监测要求独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 开路判据 I < 2%·Isc 且 V ≥ 92%·Voc；bDaylight 由
 *                         辐照计或逆变器直流功率给出，无辐照计时不得置 TRUE。
 *                         本件不区分"熔断器熔断"与"接头松"，只判开路。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCurrent  : REAL ｜ 组串电流（A）
// [IN   ] rVoltage  : REAL ｜ 组串电压（V，MPPT 工作点电压）
// [IN   ] rVocRef   : REAL ｜ 该组串的参考开路电压（V，按温度修正后）
// [IN   ] rIscRef   : REAL ｜ 该组串的参考短路电流（A，按辐照修正后）
// [IN   ] bDaylight : BOOL ｜ TRUE=有有效辐照（否则一律不判）
// [OUT  ] bOpen     : BOOL ｜ 判为开路
// [OUT  ] bSuspect  : BOOL ｜ 电流偏低但电压不足，疑似遮挡/污渍（非开路）
// [OUT  ] rCurrentPct : REAL ｜ 电流占参考短路电流的百分比
// [OUT  ] bValid    : BOOL ｜ 入参可用于判定
// 调用示例 / usage: FC_DL_PvStringOpenDetect(rCurrent := rI, rVoltage := rV,
//   rVocRef := rVoc, rIscRef := rIsc, bDaylight := bDay,
//   bOpen => bOpen, bSuspect => bSus, rCurrentPct => rPct, bValid => bOk);
//   IF bOk AND bOpen THEN 报"组串开路"并闭锁该 MPPT 支路统计 END_IF
// 扫描周期 / scan:   纯函数；随组串采样（1~5s）调用；判据内含百分比，无需滤波，
//                     抖动抑制由上层延时确认完成
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvStringOpenDetect : INT
VAR_INPUT
    rCurrent  : REAL;
    rVoltage  : REAL;
    rVocRef   : REAL;
    rIscRef   : REAL;
    bDaylight : BOOL;
END_VAR
VAR_OUTPUT
    bOpen       : BOOL;
    bSuspect    : BOOL;
    rCurrentPct : REAL;
    bValid      : BOOL;
END_VAR
VAR
    rIPct : REAL;
    rVPct : REAL;
END_VAR

FC_DL_PvStringOpenDetect := 0;
bOpen := FALSE;
bSuspect := FALSE;
rCurrentPct := 0.0;
bValid := FALSE;

IF bDaylight AND (rVocRef > 1.0) AND (rIscRef > 0.05) THEN
    bValid := TRUE;
    rIPct := rCurrent / rIscRef * 100.0;
    rVPct := rVoltage / rVocRef * 100.0;
    rCurrentPct := rIPct;

    IF (rIPct < 2.0) AND (rVPct >= 92.0) THEN
        (* 电流没了、电压还在 → 开路（熔断/断线/接头脱落） *)
        bOpen := TRUE;
    ELSIF (rIPct < 50.0) AND (rVPct < 92.0) THEN
        (* 电流低且电压也塌 → 更可能是遮挡、积灰或旁路二极管导通 *)
        bSuspect := TRUE;
    END_IF
END_IF

END_FUNCTION
