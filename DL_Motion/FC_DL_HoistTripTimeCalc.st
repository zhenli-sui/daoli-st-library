(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HoistTripTimeCalc
 * 中文功能 (Summary)    : 提升机单程运行时间含启停附加
 * 开源溯源 (Provenance) : clean-room 自研 / clean-room self-developed, no external source
 * 所属子库 (Sublibrary) : DL_Motion ｜ 族 F5 提升机
 * 复杂度   (Complexity) : C1 ｜ 批次 R97
 * 平台     (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop, 纯 IEC 61131-3 第 3 版
 * 量纲     (Units)      : m 米; m/s; s 秒; 附加时间含抱闸释放与就位确认
 * 防御契约 (Contract)   : 段1 出口安全预置; 段2 入参并集非有限双判; 段3 组态域闸;
 *                         段5 出口并集复检; 任一闸命中即把实值出口改写为安全值并置 xValid := FALSE
 * 修改记录 (Revision)   : v1.0.0 R97 初版
 *==============================================================================*)
FUNCTION FC_DL_HoistTripTimeCalc : REAL
VAR_INPUT
    fDistM : REAL := 0.0;   // 提升行程 [m] / hoist travel [m]
    fVavgMps : REAL := 0.0;   // 平均速度 [m/s] / average speed [m/s]
    fDelaySec : REAL := 0.0;   // 启停附加时间 [s] / start-stop overhead [s]
END_VAR
VAR_OUTPUT
    fTimeSec : REAL;   // 单程时间 [s] / single trip time [s]
    fTimeMin : REAL;   // 单程时间 [min] / single trip time [min]
    fCycleSec : REAL;   // 往返周期时间 [s] / round-trip cycle time [s]
    xValid : BOOL;   // 计算有效性 / calculation validity
    uCause : UINT ;   // 成因码 / cause code
END_VAR
VAR CONSTANT
    cSecPerMin : REAL := 60.0;   // 1 min = 60 s / seconds per minute
    cTwo : REAL := 2.0;   // 往返系数 2 / round-trip factor
    cEps : REAL := 1.0E-6;   // 除零判据下限 / divide-by-zero floor
    cNone : UINT := 0;   // 成因码：无故障 / cause code none
    cNonFin : UINT := 1;   // 成因码：非有限量 / cause non-finite
    cDom : UINT := 2;   // 成因码：越域 / cause out of domain
END_VAR
VAR
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口预置安全缺省「R21 / R22」 ----------
    fTimeSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fTimeMin := 0.0;                                 // 实值出口安全预置 / real output safe preset
    fCycleSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE

// ---------- 段2 入参并集非有限双判「R19」 ----------
xFinAll := (fDistM = fDistM) AND ((fDistM - fDistM) = 0.0) AND (fVavgMps = fVavgMps) AND ((fVavgMps - fVavgMps) = 0.0) AND (fDelaySec = fDelaySec) AND ((fDelaySec - fDelaySec) = 0.0);
uCause  := cNone;                            // 成因预置：无故障 / cause preset none
IF NOT xFinAll THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fTimeSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTimeMin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCycleSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fDistM <= 0.0) OR (fDistM > 10000.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fTimeSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTimeMin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCycleSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fVavgMps <= cEps) OR (fVavgMps > 30.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fTimeSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTimeMin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCycleSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段3 组态域闸「R4」 ----------
IF (fDelaySec < 0.0) OR (fDelaySec > 600.0) THEN
    uCause := cDom;                                // 成因落码 / cause recorded
    fTimeSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTimeMin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCycleSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF

// ---------- 段4 算法主体 ----------
fTimeSec  := (fDistM / fVavgMps) + fDelaySec;   // 行程除均速加附加 [s] / travel over speed plus overhead
fTimeMin  := fTimeSec / cSecPerMin;              // s 除 60 得 min / seconds to minutes
fCycleSec := cTwo * fTimeSec;                    // 往返按双程计 [s] / round trip

// ---------- 段5 出口并集复检「R19 / R22」 ----------
xMidFin := (fTimeSec = fTimeSec) AND ((fTimeSec - fTimeSec) = 0.0) AND (fTimeMin = fTimeMin) AND ((fTimeMin - fTimeMin) = 0.0) AND (fCycleSec = fCycleSec) AND ((fCycleSec - fCycleSec) = 0.0);
IF NOT xMidFin THEN
    uCause := cNonFin;                                // 成因落码 / cause recorded
    fTimeSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fTimeMin := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    fCycleSec := 0.0;                                 // 实值出口改写安全值 / real output forced safe
    xValid := FALSE;                             // 有效性置 FALSE / validity FALSE
    RETURN;                                      // 早退：禁止 NaN 或 Inf 直穿 / early return, no NaN-Inf passthrough
END_IF
xValid := TRUE;                              // 链路有效 / chain valid
FC_DL_HoistTripTimeCalc := fTimeSec;                            // 返回值 / return value
END_FUNCTION
