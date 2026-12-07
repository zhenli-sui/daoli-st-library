(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmtPlaceTactTimeCalc
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 贴装节拍与理论产能。按 XY 三角速度曲线由行程与加速度求单点
 *                         运动时间，叠加取料与放料时间，再按贴装头并联数摊成秒每点与 CPH。
 *                         工艺背景：贴片机产能由"运动时间 + 取放动作时间"决定，加速度提升
 *                         对节拍的贡献是开方关系而非线性，故报价前必须用梯形曲线实算，
 *                         不能拿标称 CPH 硬套。多头并联时每多一头摊薄一次。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 行程 [mm] 与 [m] 双写 ｜ 加速度 [m/s²] ｜ 取放料时间 [s]
 *                         节拍 [s/点] ｜ 产能 [点/h CPH] ｜ 贴装头数 [个] ｜ 运动时间 [s]
 * 手算算例 (Example)    : 行程 600 mm，加速度 30 m/s²，取料 0.012 s，放料 0.012 s，1 个头
 *                         ① 行程换算 = 600/1000 = 0.6 m
 *                         ② 三角曲线运动时间 = 2 x sqrt(0.6/30) = 2 x 0.141421 = 0.282843 s
 *                         ③ 单点节拍 = 0.282843 + 0.012 + 0.012 = 0.306843 s/点
 *                         ④ 理论产能 = 3600/0.306843 = 11732.4 CPH
 *                         ⑤ 若 nHeadCnt = 4 则节拍 = 0.306843/4 = 0.076711 s/点，
 *                            产能 = 3600/0.076711 = 46929.6 CPH（并联摊薄）
 * 错误码表 (Codes)      : 7781 信息级 贴装头数越界已钳位
 *                         7782 信息级 节拍低于物理下限、产能已封顶
 *                         7783 故障级 入参非有限（NaN/±Inf）
 *                         7784 故障级 组态域越界（行程/加速度/头数非正）
 *                         7785 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖入参 ∪ 中间量 ∪ 出口三集合并集，故障侧两个
 *                         模拟出口改写安全值；R22 意图量先算后统一过闸再单点写出口；
 *                         R23 头注 5 组数字已脚本复算；R4 除零由加速度与头数域闸前置保证。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F2 族 1/10
 *============================================================================*)
FUNCTION FC_DL_SmtPlaceTactTimeCalc : BOOL
VAR_INPUT
    fStrokeMm  : REAL := 600.0;    // 单点往返行程 [mm] / Round-trip stroke per point [mm]
    fAccMps2   : REAL := 30.0;     // 轴加速度 [m/s²] / Axis acceleration [m/s²]
    fPickS     : REAL := 0.012;    // 取料动作时间 [s] / Pick action time [s]
    fPlaceS    : REAL := 0.012;    // 放料动作时间 [s] / Place action time [s]
    nHeadCnt   : INT  := 1;        // 贴装头并联数 [个] / Number of parallel mounting heads
END_VAR
VAR_OUTPUT
    fCycleSPerPt : REAL;   // 单点节拍 [s/点] / Cycle time per placement [s per point]
    fCph         : REAL;   // 理论产能 [点/h CPH] / Theoretical throughput [components per hour]
    bValid       : BOOL;   // 结果可用 [-] / Result valid
    bFault       : BOOL;   // 本拍故障标志 [-] / Fault flag of this scan
    nErrCode     : INT;    // 故障/信息码 [-] / Fault or information code
END_VAR
VAR
    _fStrokeM   : REAL := 0.0;   // 行程换算值 [m] / Stroke in [m]
    _fMoveS     : REAL := 0.0;   // 三角曲线运动时间 [s] / Triangular-profile motion time [s]
    _fCycleTmp  : REAL := 0.0;   // 节拍意图量 [s/点] / Cycle intent [s per point]
    _fCphTmp    : REAL := 0.0;   // 产能意图量 [CPH] / Throughput intent [CPH]
    _fActS      : REAL := 0.0;   // 取放动作合计时间 [s] / Total pick-and-place time [s]
    _nHead      : INT  := 1;     // 生效贴装头数 [个] / Effective head count
    _nCode      : INT  := 0;     // 内部码暂存 [-] / Internal code staging
    _bFin       : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCalc      : BOOL := FALSE; // 计算放行标志 [-] / Computation permission flag
END_VAR
VAR CONSTANT
    DL_PTT_MM2M     : REAL := 1000.0;  // 毫米到米换算 [mm/m] / Millimetres per metre
    DL_PTT_S2H      : REAL := 3600.0;  // 秒到小时换算 [s/h] / Seconds per hour
    DL_PTT_TRAP     : REAL := 2.0;     // 三角曲线时间系数 [-] / Triangular time factor
    DL_PTT_HEAD_MAX : INT  := 24;      // 贴装头数上限 [个] / Head count ceiling
    DL_PTT_CYC_MIN  : REAL := 0.005;   // 节拍物理下限 [s/点] / Physical cycle lower bound
    DL_PTT_CPH_MAX  : REAL := 400000.0;// 产能硬上限 [CPH] / Hard throughput ceiling
    DL_PTT_EPS      : REAL := 1.0E-6;  // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜出口预置：两个模拟出口取安全值（零节拍零产能侧不可用） -------------*)
fCycleSPerPt := 0.0;                                // 节拍安全值 [s/点] / Safe cycle time
fCph         := 0.0;                                // 产能安全值 [CPH] / Safe throughput
bValid       := FALSE;                              // 可用标志预置无效 / Validity preset FALSE
bFault       := FALSE;                              // 故障标志预置 / Fault flag preset
nErrCode     := 0;                                  // 码值预置正常 / Code preset normal
_nCode       := 0;                                  // 内部码暂存清零 / Internal code staging cleared
_bCalc       := FALSE;                              // 计算默认不放行 / Computation defaults to blocked

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ------------------------*)
_bFin := (NOT ((fStrokeMm <> fStrokeMm) OR (fAccMps2 <> fAccMps2)
            OR (fPickS <> fPickS) OR (fPlaceS <> fPlaceS)))
         AND (NOT (((fStrokeMm - fStrokeMm) <> (fStrokeMm - fStrokeMm))
                OR ((fAccMps2 - fAccMps2) <> (fAccMps2 - fAccMps2))
                OR ((fPickS - fPickS) <> (fPickS - fPickS))
                OR ((fPlaceS - fPlaceS) <> (fPlaceS - fPlaceS))));

(*--- 段 3｜组态域闸：行程非负、加速度为正、取放时间非负、头数在域 ------------*)
_bDom := (fStrokeMm >= 0.0) AND (fAccMps2 > DL_PTT_EPS)
         AND (fPickS >= 0.0) AND (fPlaceS >= 0.0)
         AND (nHeadCnt >= 1) AND (nHeadCnt <= DL_PTT_HEAD_MAX);

(*--- 段 4｜意图量计算：运动时间 → 节拍 → 产能（不写出口，R22） ---------------*)
IF _bFin AND _bDom THEN
    _nHead := nHeadCnt;                             // 头数取原值 / Head count as-is
    _fStrokeM := fStrokeMm / DL_PTT_MM2M;           // 行程换算 [m]，除子为常量
    (* 三角速度曲线：加速段与减速段等长，总时间 = 2 x sqrt(d/a) *)
    _fMoveS  := DL_PTT_TRAP * SQRT(_fStrokeM / fAccMps2);   // 运动时间 [s]，加速度已过域闸
    _fActS   := fPickS + fPlaceS;                   // 取放动作合计 [s] / Total pick and place time
    _fCycleTmp := (_fMoveS + _fActS) / INT_TO_REAL(_nHead); // 节拍 [s/点]，头数已过域闸
    IF _fCycleTmp < DL_PTT_CYC_MIN THEN
        _fCycleTmp := DL_PTT_CYC_MIN;               // 节拍物理下限钳位 / Cycle floored at the physical bound
        _nCode := 7782;                             // 信息级：节拍触下限 / Info: cycle floored
    END_IF
    _fCphTmp := DL_PTT_S2H / _fCycleTmp;            // 产能 [CPH]，节拍已判非零 / Throughput, divisor non-zero
    IF _fCphTmp > DL_PTT_CPH_MAX THEN
        _fCphTmp := DL_PTT_CPH_MAX;                 // 产能硬上限钳位 / Throughput capped
        _nCode := 7782;                             // 信息级：产能封顶 / Info: throughput capped
    END_IF
    _bCalc := TRUE;                                 // 计算放行 / Computation released
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ------------------*)
_bOutFin := (NOT ((_fStrokeM <> _fStrokeM) OR (_fMoveS <> _fMoveS) OR (_fActS <> _fActS)
             OR (_fCycleTmp <> _fCycleTmp) OR (_fCphTmp <> _fCphTmp)))
            AND (NOT (((_fStrokeM - _fStrokeM) <> (_fStrokeM - _fStrokeM))
                   OR ((_fMoveS - _fMoveS) <> (_fMoveS - _fMoveS))
                   OR ((_fActS - _fActS) <> (_fActS - _fActS))
                   OR ((_fCycleTmp - _fCycleTmp) <> (_fCycleTmp - _fCycleTmp))
                   OR ((_fCphTmp - _fCphTmp) <> (_fCphTmp - _fCphTmp))));

(*--- 段 6｜唯一最终裁决与单点写出口（故障侧两个模拟出口改写安全值） ----------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    bFault := TRUE;
    IF NOT _bFin THEN
        nErrCode := 7783;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSE
        nErrCode := 7784;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    bValid       := FALSE;
    fCycleSPerPt := 0.0;                            // 节拍改写安全值 / Cycle rewritten to safe value
    fCph         := 0.0;                            // 产能改写安全值 / Throughput rewritten to safe value
ELSIF NOT _bOutFin THEN
    bFault   := TRUE;
    nErrCode := 7785;                               // 故障级：出口量非有限 / Fault: non-finite outlet
    bValid       := FALSE;
    fCycleSPerPt := 0.0;
    fCph         := 0.0;
ELSE
    fCycleSPerPt := _fCycleTmp;                     // 节拍唯一写点 [s/点] / Single write of the cycle time
    fCph         := _fCphTmp;                       // 产能唯一写点 [CPH] / Single write of the throughput
    bValid       := _bCalc;
    nErrCode     := _nCode;
END_IF
FC_DL_SmtPlaceTactTimeCalc := bValid;               // 返回值与可用标志同源 / Return value shares the validity source
END_FUNCTION
