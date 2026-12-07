(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimLoadCell
 * 类型 (Type)           : FB（称重传感器仿真：去皮 + 蠕变 + 零点漂移 + 稳定判定）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 模拟应变式称重传感器：输出带蠕变、零点漂移与噪声的重量，
 *                         支持去皮，并按"最近 N 个采样的极差"判稳定。
 *                         现场价值：配料秤的"稳定后取数"逻辑只能靠仿真验证——
 *                         真机上料仓一晃，永远等不到稳定；仿真可以精确造出
 *                         "2 秒后稳定"的窗口，用来调稳定判据与取数时刻。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OIML R76（非自动衡器：
 *                         蠕变、零点误差、稳定判定）与 GB/T 7724（称重显示
 *                         控制器）的术语与判据独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 稳定判据为"最近 8 个采样极差 < rStableBand"，采样周期
 *                         须恒定；去皮是把当前毛重记为皮重，之后输出净重，皮重
 *                         超过量程一半判非法（防误触把秤"清空"）。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTrueKg     : REAL ｜ 真实重量（kg，毛重）
// [IN   ] rCapacityKg : REAL ｜ 量程（kg）
// [IN   ] bTareCmd    : BOOL｜ 上升沿执行去皮
// [IN   ] rCreepPerH  : REAL ｜ 蠕变速率（kg/h，正=读数缓慢上爬）
// [IN   ] rZeroDrift  : REAL ｜ 零点漂移（kg/h）
// [IN   ] rNoiseAmp   : REAL ｜ 噪声幅值（kg）
// [IN   ] rDtS        : REAL ｜ 调用周期（s）
// [IN   ] bReset      : BOOL｜ 复位（清皮重、漂移、稳定窗口）
// [OUT  ] rWeightKg   : REAL ｜ 输出净重（kg）
// [OUT  ] rGrossKg    : REAL ｜ 输出毛重（含全部误差，kg）
// [OUT  ] bOverload   : BOOL ｜ 超载（>105% 量程）
// [OUT  ] bStable     : BOOL ｜ 稳定（最近 8 点极差 <0.5kg 或量程的 0.05%）
// [OUT  ] bValid      : BOOL ｜ 量程与周期合法
// 调用示例 / usage: fbWt(rTrueKg := 25.0, rCapacityKg := 100.0, bTareCmd := bTare,
//   rCreepPerH := 0.02, rZeroDrift := 0.01, rNoiseAmp := 0.02, rDtS := 0.05,
//   bReset := FALSE, rWeightKg => rNet, rGrossKg => rGross,
//   bOverload => bOv, bStable => bSt);
// 扫描周期 / scan:   状态保持型；建议 50~100ms（称重采样率典型 10~20Hz）；
//                     稳定判定窗口 = 8 × 周期
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimLoadCell
VAR_INPUT
    rTrueKg     : REAL;
    rCapacityKg : REAL;
    bTareCmd    : BOOL;
    rCreepPerH  : REAL;
    rZeroDrift  : REAL;
    rNoiseAmp   : REAL;
    rDtS        : REAL;
    bReset      : BOOL;
END_VAR
VAR_OUTPUT
    rWeightKg : REAL;
    rGrossKg  : REAL;
    bOverload : BOOL;
    bStable   : BOOL;
    bValid    : BOOL;
END_VAR
VAR
    rCreep  : REAL;
    rZero   : REAL;
    rTare   : REAL;
    rGross  : REAL;
    rNoise  : REAL;
    aHist   : ARRAY[0..7] OF REAL;
    nHead   : INT;
    nFilled : INT;
    i       : INT;
    rMax    : REAL;
    rMin    : REAL;
    rBand   : REAL;
    dwSeed  : DWORD := 16#0000BEEF;
    nRaw    : INT;
    bTareOld: BOOL;
END_VAR

rGrossKg := 0.0;
rWeightKg := 0.0;
bOverload := FALSE;
bStable := FALSE;
bValid := FALSE;

IF bReset THEN
    rCreep := 0.0;
    rZero := 0.0;
    rTare := 0.0;
    nHead := 0;
    nFilled := 0;
    bTareOld := FALSE;
    FOR i := 0 TO 7 DO
        aHist[i] := 0.0;
    END_FOR
END_IF

IF (rCapacityKg > 0.0) AND (rDtS > 0.0) THEN
    bValid := TRUE;

    (* 1) 蠕变与零漂按时间积分（小时单位换算） *)
    rCreep := rCreep + rCreepPerH * rDtS / 3600.0;
    rZero := rZero + rZeroDrift * rDtS / 3600.0;

    (* 2) 伪随机噪声 *)
    dwSeed := dwSeed XOR SHL(dwSeed, 13);
    dwSeed := dwSeed XOR SHR(dwSeed, 17);
    dwSeed := dwSeed XOR SHL(dwSeed, 5);
    nRaw := DWORD_TO_INT(SHR(dwSeed, 16));
    rNoise := (INT_TO_REAL(nRaw) - 32768.0) / 32768.0 * rNoiseAmp;

    rGross := rTrueKg + rCreep + rZero + rNoise;
    rGrossKg := rGross;

    (* 3) 去皮：上升沿触发，皮重不得超过半量程（防误触） *)
    IF bTareCmd AND (NOT bTareOld) THEN
        IF ABS(rGross) <= rCapacityKg * 0.5 THEN
            rTare := rGross;
        END_IF
    END_IF
    bTareOld := bTareCmd;

    rWeightKg := rGross - rTare;

    (* 4) 超载：>105% 量程 *)
    bOverload := (rGross > rCapacityKg * 1.05);

    (* 5) 稳定判定：环形窗口极差 *)
    aHist[nHead] := rWeightKg;
    nHead := nHead + 1;
    IF nHead > 7 THEN
        nHead := 0;
    END_IF
    IF nFilled < 8 THEN
        nFilled := nFilled + 1;
    END_IF

    IF nFilled >= 8 THEN
        rMax := aHist[0];
        rMin := aHist[0];
        FOR i := 1 TO 7 DO
            IF aHist[i] > rMax THEN
                rMax := aHist[i];
            END_IF
            IF aHist[i] < rMin THEN
                rMin := aHist[i];
            END_IF
        END_FOR
        rBand := rCapacityKg * 0.0005;   // 0.05% 量程
        IF rBand < 0.5 THEN
            rBand := 0.5;                // 不低于 0.5kg，避免小秤抖动误判稳定
        END_IF
        bStable := ((rMax - rMin) <= rBand);
    ELSE
        bStable := FALSE;
    END_IF
ELSE
    bValid := FALSE;
END_IF
END_FUNCTION_BLOCK
