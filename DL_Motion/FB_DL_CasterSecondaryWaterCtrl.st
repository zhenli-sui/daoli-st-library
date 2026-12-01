(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CasterSecondaryWaterCtrl
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 二冷区比水量随拉速比例给定。四段冷却区各自独立的比水量参数
 *                         [L/kg] 乘以钢水质量流量得各区水量 [L/min]，汇总成总水量 [m³/h]；
 *                         总水量低于低限并持续 nLowScanMax 拍即判低水量联锁。
 *                         工艺背景：二冷水把铸坯表面温度控制在脆性区之上，比水量必须随
 *                         拉速同步缩放，否则拉速一降就过冷、一升就回温不足而鼓肚。
 *                         四段独立参数化是因为足辊段、扇形段 1~3 换热条件差异极大。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）；铸坯断面与钢液密度由常量承担
 * 单位 (Units)          : 拉速 [m/min] ｜ 比水量 [L/kg] ｜ 钢水质量流量 [kg/min]
 *                         区分水量 [L/min] ｜ 总水量 [m³/h] ｜ 低限流量 [L/min]
 *                         断面面积 [m²] ｜ 钢液密度 [t/m³] ｜ 区使能 [0/1]
 * 手算算例 (Example)    : 拉速 1.2 m/min，断面 0.24 m²，钢液 7.40 t/m³
 *                         比水量 {0.40, 0.35, 0.25, 0.20} L/kg，四区全投
 *                         ① 质量流量 = 0.24 x 7.40 x 1000 x 1.2 = 2131.2 kg/min
 *                         ② 一区 = 0.40 x 2131.2 = 852.48 L/min
 *                         ③ 二区 = 0.35 x 2131.2 = 745.92 L/min
 *                         ④ 三区 = 0.25 x 2131.2 = 532.80 L/min
 *                         ⑤ 四区 = 0.20 x 2131.2 = 426.24 L/min
 *                         ⑥ 总水量 = 852.48+745.92+532.80+426.24 = 2557.44 L/min
 *                         ⑦ 换算 = 2557.44 x 60/1000 = 153.446400 m³/h
 *                         ⑧ 2557.44 L/min 远高于低限 300 L/min → 不联锁，bReady = TRUE
 * 错误码表 (Codes)      : 7761 信息级 某区比水量越界已钳位
 *                         7762 故障级 总水量低于低限并持续到判定拍数，低水量联锁
 *                         7763 故障级 入参非有限（NaN/±Inf）
 *                         7764 故障级 组态域越界（拉速为负或区使能非法）
 *                         7765 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖入参（含两个数组共 8 个浮点元素）∪ 中间量
 *                         ∪ 出口（4 个水量元素 + 总水量）三集合并集，联锁侧 5 个
 *                         模拟出口全部改写安全值；R20 低水量计数 _nLowCnt 为跨拍量，
 *                         在复位沿与失能沿双路径清零（R21 声明处带安全初值）；
 *                         R22 意图量先算后统一过闸再单点写出口；R7 数组下标用 INT。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F1 族 7/10
 *============================================================================*)
FUNCTION_BLOCK FB_DL_CasterSecondaryWaterCtrl
VAR_INPUT
    bEnable       : BOOL  := FALSE;   // 使能 [-] / Enable
    bReset        : BOOL  := FALSE;   // 复位（上升沿），清低水量计数 [-] / Reset rising edge, clears the counter
    fCastSpeedMpm : REAL  := 1.20;    // 拉速实测 [m/min] / Casting speed measured [m per min]
    afRatioLkg    : ARRAY[1..4] OF REAL;  // 各区比水量 [L/kg]，下标 1..4，建议 0.40/0.35/0.25/0.20
    anZoneEn      : ARRAY[1..4] OF INT;   // 各区投运标志 [0/1]，下标 1..4 / Zone enable, index 1..4
END_VAR
VAR_OUTPUT
    afWaterLmin : ARRAY[1..4] OF REAL;  // 各区水量 [L/min]，下标 1..4 / Zone water flow [L/min], index 1..4
    fTotalM3h   : REAL;                 // 总水量 [m³/h] / Total water flow [m³/h]
    bReady      : BOOL;                 // 二冷就绪（无联锁）[-] / Secondary cooling ready
    bFault      : BOOL;                 // 故障标志 [-] / Fault flag
    nErrCode    : INT;                  // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _afWaterTmp : ARRAY[1..4] OF REAL;  // 各区水量意图量 [L/min]，段 1 每拍清零 / Zone water intent, cleared in segment 1
    _fMassFlow  : REAL := 0.0;    // 钢水质量流量 [kg/min] / Steel mass flow [kg/min]
    _fRatio     : REAL := 0.0;    // 生效比水量 [L/kg] / Effective specific water
    _fTotalLmin : REAL := 0.0;    // 总水量意图量 [L/min] / Total water intent [L/min]
    _fTotalTmp  : REAL := 0.0;    // 总水量意图量 [m³/h] / Total water intent [m³/h]
    _nIdx       : INT  := 1;      // 区循环下标 [1..4] / Zone loop index
    _nCode      : INT  := 0;      // 内部码暂存 [-] / Internal code staging
    _nLowCnt    : INT  := 0;      // 低水量持续拍数计数器（跨拍） / Low-water scan counter, cross-scan
    _bFin       : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE;  // 出口集有限性闸 [-] / Outlet finiteness gate
    _bLow       : BOOL := FALSE;  // 低水量单拍标志 [-] / Low-water flag of this scan
    _bLowLatch  : BOOL := FALSE;  // 低水量联锁锁存 [-] / Low-water interlock latch
    _bRatioClamp: BOOL := FALSE;  // 比水量钳位标志 [-] / Ratio clamp flag
    _bZoneBad   : BOOL := FALSE;  // 区使能非法标志 [-] / Illegal zone enable flag
    _bRstPrev   : BOOL := FALSE;  // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit      : BOOL := FALSE;  // 首扫标志 [-] / First-scan flag
END_VAR
VAR CONSTANT
    DL_SWC_AREA    : REAL := 0.24;    // 铸坯断面面积 [m²] / Strand section area [m²]
    DL_SWC_RHO     : REAL := 7.40;    // 钢液密度 [t/m³] / Liquid steel density [t per m³]
    DL_SWC_KGT     : REAL := 1000.0;  // 吨到千克换算 [kg/t] / Kilograms per tonne
    DL_SWC_ZONE    : INT  := 4;       // 冷却区数 [区] / Zone count
    DL_SWC_R_MIN   : REAL := 0.00;    // 比水量下限 [L/kg] / Specific water lower bound
    DL_SWC_R_MAX   : REAL := 3.00;    // 比水量上限 [L/kg] / Specific water upper bound
    DL_SWC_MIN_L   : REAL := 300.0;   // 总水量低限 [L/min] / Total water lower limit
    DL_SWC_M3H     : REAL := 60.0;    // 分钟到小时换算 [min/h] / Minutes per hour
    DL_SWC_L2M3    : REAL := 1000.0;  // 升到立方米换算 [L/m³] / Litres per cubic metre
    DL_SWC_NLOWMAX : INT  := 10;      // 低水量判定拍数上限 [拍] / Low-water decision scan count
    DL_SWC_V_MAX   : REAL := 8.0;     // 拉速上限 [m/min] / Casting speed ceiling [m per min]
END_VAR

(*--- 段 1｜每拍预置：四个水量出口先清零（安全侧），单拍标志预清零 -------------*)
FOR _nIdx := 1 TO DL_SWC_ZONE DO
    IF _nIdx <= DL_SWC_ZONE THEN
        afWaterLmin[_nIdx] := 0.0;                  // 水量出口先清（安全侧） / Water outlet cleared first, fail-safe
        _afWaterTmp[_nIdx] := 0.0;                  // 水量意图量清零 / Water intent cleared
    END_IF
END_FOR
fTotalM3h  := 0.0;                                  // 总水量预置零 / Total water preset zero
bReady     := FALSE;                                // 就绪标志预置 FALSE / Ready preset FALSE
bFault     := FALSE;                                // 故障标志预置 / Fault flag preset
nErrCode   := 0;                                    // 码值预置正常 / Code preset normal
_nCode     := 0;                                    // 内部码每拍重算 / Code recomputed every scan
_bLow      := FALSE;                                // 低水量标志预清 / Low-water flag pre-cleared
_bRatioClamp := FALSE;                              // 钳位标志预清 / Clamp flag pre-cleared
_bZoneBad  := FALSE;                                // 区使能非法标志预清 / Illegal-zone flag pre-cleared
_fMassFlow := 0.0;                                  // 质量流量预置零 / Mass flow preset zero
_fTotalLmin := 0.0;                                 // 总水量预置零 / Total water preset zero

(*--- 段 2｜首扫与复位沿：低水量计数与联锁锁存清零回安全初值（R20/R21） --------*)
IF NOT _bInit THEN
    _nLowCnt   := 0;                                // 计数器安全初值 / Safe initial counter
    _bLowLatch := FALSE;                            // 联锁锁存安全初值 / Safe initial interlock latch
    _bInit     := TRUE;                             // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    _nLowCnt   := 0;                                // 作用域一：清跨拍计数 / Scope one: clear the cross-scan counter
    _bLowLatch := FALSE;                            // 作用域二：清联锁锁存 / Scope two: clear the interlock latch
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸：标量 + 两个数组全枚举（R272 引脚集合全覆盖） ---------*)
_bFin := (NOT ((fCastSpeedMpm <> fCastSpeedMpm)))
         AND (NOT ((fCastSpeedMpm - fCastSpeedMpm) <> (fCastSpeedMpm - fCastSpeedMpm)));
FOR _nIdx := 1 TO DL_SWC_ZONE DO
    IF _nIdx <= DL_SWC_ZONE THEN
        IF (afRatioLkg[_nIdx] <> afRatioLkg[_nIdx])
           OR ((afRatioLkg[_nIdx] - afRatioLkg[_nIdx]) <> (afRatioLkg[_nIdx] - afRatioLkg[_nIdx])) THEN
            _bFin := FALSE;                         // 数组元素非有限即整闸失效 / Any non-finite element fails the gate
        END_IF
    END_IF
END_FOR

(*--- 段 4｜组态域闸：拉速在域、区使能只允许 0/1 -----------------------------*)
_bDom := (fCastSpeedMpm >= 0.0) AND (fCastSpeedMpm <= DL_SWC_V_MAX);
FOR _nIdx := 1 TO DL_SWC_ZONE DO
    IF _nIdx <= DL_SWC_ZONE THEN
        IF (anZoneEn[_nIdx] <> 0) AND (anZoneEn[_nIdx] <> 1) THEN
            _bZoneBad := TRUE;                      // 区使能只允许 0/1 / Zone enable only allows 0 or 1
        END_IF
    END_IF
END_FOR
IF _bZoneBad THEN
    _bDom := FALSE;                                 // 非法区使能判组态越界 / Illegal zone enable fails the domain gate
END_IF

(*--- 段 5｜意图量计算：质量流量 → 各区水量 → 总水量（不写出口，R22） ----------*)
IF _bFin AND _bDom THEN
    _fMassFlow := DL_SWC_AREA * DL_SWC_RHO * DL_SWC_KGT * fCastSpeedMpm;   // 质量流量 [kg/min]
    FOR _nIdx := 1 TO DL_SWC_ZONE DO
        IF _nIdx <= DL_SWC_ZONE THEN
            IF anZoneEn[_nIdx] = 1 THEN
                _fRatio := afRatioLkg[_nIdx];       // 比水量取原值 [L/kg] / Specific water as-is
                IF _fRatio > DL_SWC_R_MAX THEN
                    _fRatio := DL_SWC_R_MAX;        // 上限钳位 / Clamped to the upper bound
                    _bRatioClamp := TRUE;           // 钳位标志 / Clamp flag raised
                ELSIF _fRatio < DL_SWC_R_MIN THEN
                    _fRatio := DL_SWC_R_MIN;        // 下限钳位 / Clamped to the lower bound
                    _bRatioClamp := TRUE;           // 钳位标志 / Clamp flag raised
                END_IF
                _afWaterTmp[_nIdx] := _fRatio * _fMassFlow;   // 分区水量 [L/min] / Zone water
                _fTotalLmin := _fTotalLmin + _afWaterTmp[_nIdx];  // 总水量累加 [L/min] / Total accumulated
            ELSE
                _afWaterTmp[_nIdx] := 0.0;          // 未投运区水量为零 / Non-committed zone contributes zero
            END_IF
        END_IF
    END_FOR
    _fTotalTmp := _fTotalLmin * DL_SWC_M3H / DL_SWC_L2M3;   // 总水量 [m³/h] / Total water [m³/h]
    _bLow := (_fTotalLmin < DL_SWC_MIN_L);          // 低水量判据 [L/min] / Low-water criterion
    IF _bRatioClamp THEN
        _nCode := 7761;                             // 信息级：比水量越界已钳位 / Info: ratio clamped
    END_IF
END_IF

(*--- 段 6｜低水量持续计数（跨拍量；仅在与许可成立时累加，达到上限即锁存） ------*)
IF _bFin AND _bDom AND bEnable AND _bLow THEN
    IF _nLowCnt < DL_SWC_NLOWMAX THEN
        _nLowCnt := _nLowCnt + 1;                   // 低水量拍数累加 / Low-water scan count increments
    END_IF
ELSE
    _nLowCnt := 0;                                  // 许可不成立即清零（撤销语义，R20） / Cleared when permission drops
END_IF
IF _nLowCnt >= DL_SWC_NLOWMAX THEN
    _bLowLatch := TRUE;                             // 低水量联锁锁存 / Low-water interlock latches
END_IF
IF (NOT bEnable) AND (NOT _bLow) THEN
    _bLowLatch := FALSE;                            // 解除路径：失能且水量恢复（可到达） / Release path reachable
END_IF

(*--- 段 7｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ------------------*)
_bOutFin := (NOT ((_fMassFlow <> _fMassFlow) OR (_fTotalLmin <> _fTotalLmin) OR (_fTotalTmp <> _fTotalTmp)))
            AND (NOT (((_fMassFlow - _fMassFlow) <> (_fMassFlow - _fMassFlow))
                   OR ((_fTotalLmin - _fTotalLmin) <> (_fTotalLmin - _fTotalLmin))
                   OR ((_fTotalTmp - _fTotalTmp) <> (_fTotalTmp - _fTotalTmp))));
FOR _nIdx := 1 TO DL_SWC_ZONE DO
    IF _nIdx <= DL_SWC_ZONE THEN
        IF (_afWaterTmp[_nIdx] <> _afWaterTmp[_nIdx])
           OR ((_afWaterTmp[_nIdx] - _afWaterTmp[_nIdx]) <> (_afWaterTmp[_nIdx] - _afWaterTmp[_nIdx])) THEN
            _bOutFin := FALSE;                      // 出口元素非有限即整闸失效 / Any non-finite outlet element fails the gate
        END_IF
    END_IF
END_FOR

(*--- 段 8｜唯一最终出口（联锁/故障侧 5 个模拟出口全部改写安全值，R19） --------*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) THEN
    bFault  := TRUE;                                // 硬故障 / Hard fault
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 7763;                           // 故障级：入参或出口非有限 / Fault: non-finite input or outlet
    ELSE
        nErrCode := 7764;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    FOR _nIdx := 1 TO DL_SWC_ZONE DO
        IF _nIdx <= DL_SWC_ZONE THEN
            afWaterLmin[_nIdx] := 0.0;              // 分区水量改写安全值 / Zone water rewritten to safe value
        END_IF
    END_FOR
    fTotalM3h := 0.0;                               // 总水量改写安全值 / Total water rewritten to safe value
    bReady    := FALSE;                             // 就绪标志强制 FALSE / Ready forced FALSE
ELSIF _bLowLatch THEN
    bFault  := TRUE;
    nErrCode := 7762;                               // 故障级：低水量联锁（锁存回放） / Fault: latched low-water interlock
    FOR _nIdx := 1 TO DL_SWC_ZONE DO
        IF _nIdx <= DL_SWC_ZONE THEN
            afWaterLmin[_nIdx] := 0.0;              // 联锁时水量改写安全值 / Water rewritten to safe value on interlock
        END_IF
    END_FOR
    fTotalM3h := 0.0;
    bReady    := FALSE;
ELSE
    bFault  := FALSE;
    nErrCode := _nCode;
    FOR _nIdx := 1 TO DL_SWC_ZONE DO
        IF _nIdx <= DL_SWC_ZONE THEN
            afWaterLmin[_nIdx] := _afWaterTmp[_nIdx];   // 分区水量唯一写点 [L/min] / Single write of the zone water
        END_IF
    END_FOR
    fTotalM3h := _fTotalTmp;                        // 总水量唯一写点 [m³/h] / Single write of the total water
    bReady    := bEnable AND _bFin AND _bDom AND _bOutFin;   // 就绪判据 / Ready criterion
END_IF
END_FUNCTION_BLOCK
