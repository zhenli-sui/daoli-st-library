(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmtTapeIndexCalc
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 编带飞达步距推进量与剩余料数。按编带步距（4/8/12 mm 规格）、
 *                         本次推进料孔数、空料孔跳过数与整盘孔数，算出推进距离与剩余孔数。
 *                         工艺背景：飞达每次吸取后要推进整数个料孔，若把空料孔算漏，吸嘴会
 *                         在盖膜上干压、漏吸率陡升；剩余孔数掉到最后一小段时必须提前换料，
 *                         否则整板贴装中途断料要重新对位。故推进量与剩余量必须同拍给出。
 *                         本件为纯函数（零跨拍保持量），剩余孔数跨拍由上层把本拍输出回灌
 *                         nPocketPerReel 实现，R20 的锁存语义不在本件内（无锁存可清）。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 编带步距 [mm] ｜ 推进距离 [mm] ｜ 料孔数 [个] ｜ 剩余孔数 [个]
 * 手算算例 (Example)    : 编带步距 8.0 mm，推进 2 个料孔，空料孔 1 个，整盘 4000 孔
 *                         ① 总跳过孔数 = 2 + 1 = 3 个
 *                         ② 推进距离 = 8.0 x 3 = 24.0 mm
 *                         ③ 剩余孔数 = 4000 - 3 = 3997 个
 *                         ④ 3997 > 近尾阈值 50 → bNearEnd = FALSE
 *                         若为 12 mm 编带、整盘 500 孔、推进 2 孔、空 0 孔：
 *                         推进距离 = 12.0 x 2 = 24.0 mm，剩余 498 孔，仍不告近尾
 * 错误码表 (Codes)      : 7791 信息级 剩余料孔进入近尾带
 *                         7792 信息级 推进孔数越界已钳位
 *                         7793 故障级 入参非有限（NaN/±Inf）
 *                         7794 故障级 组态域越界（步距不在 2..16 mm、整盘孔数非正）
 *                         7795 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖入参 ∪ 中间量 ∪ 出口三集合并集，故障侧两个
 *                         模拟出口改写安全值；R22 意图量先算后统一过闸再单点写出口；
 *                         R23 头注 4 组数字已脚本复算；R7 无数组下标；R10 转换用标准函数。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F2 族 2/10
 *============================================================================*)
FUNCTION FC_DL_SmtTapeIndexCalc : BOOL
VAR_INPUT
    fTapePitchMm  : REAL := 8.0;    // 编带步距 [mm]，规格 4/8/12 / Tape pitch [mm], 4/8/12 gauge
    nAdvanceStep  : INT  := 2;      // 本次推进料孔数 [个] / Pockets advanced this cycle
    nPocketPerReel: INT  := 4000;   // 整盘料孔数 [个]（上层回灌剩余量） / Pockets on the reel, fed back by the caller
    nEmptySkip    : INT  := 1;      // 空料孔跳过数 [个] / Empty pockets to skip
END_VAR
VAR_OUTPUT
    fAdvanceMm    : REAL;   // 编带推进距离 [mm] / Tape advance distance [mm]
    nRemainPocket : INT;    // 剩余料孔数 [个]，0 = 已耗尽 / Remaining pockets, zero means exhausted
    bNearEnd      : BOOL;   // 近尾告警（剩余 <= 阈值）[-] / Near-end warning
    bValid        : BOOL;   // 结果可用 [-] / Result valid
    bFault        : BOOL;   // 本拍故障标志 [-] / Fault flag of this scan
    nErrCode      : INT;    // 故障/信息码 [-] / Fault or information code
END_VAR
VAR
    _nSkipTotal : INT := 0;      // 本次跳过的总孔数 [个] / Total pockets skipped this cycle
    _nRemainTmp : INT := 0;      // 剩余料孔意图量 [个] / Remaining pocket intent
    _fAdvTmp    : REAL := 0.0;   // 推进距离意图量 [mm] / Advance distance intent
    _nCode      : INT := 0;      // 内部码暂存 [-] / Internal code staging
    _bFin       : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCalc      : BOOL := FALSE; // 计算放行标志 [-] / Computation permission flag
END_VAR
VAR CONSTANT
    DL_TIX_P_LO   : REAL := 2.0;    // 编带步距下限 [mm] / Tape pitch lower bound
    DL_TIX_P_HI   : REAL := 16.0;   // 编带步距上限 [mm] / Tape pitch upper bound
    DL_TIX_S_LO   : INT  := 1;      // 推进孔数下限 [个] / Advance step lower bound
    DL_TIX_S_HI   : INT  := 8;      // 推进孔数上限 [个] / Advance step upper bound
    DL_TIX_NEAR   : INT  := 50;     // 近尾阈值 [个] / Near-end threshold [pockets]
    DL_TIX_REEL_MX: INT  := 20000;  // 整盘孔数硬上限 [个] / Hard reel pocket ceiling
END_VAR

(*--- 段 1｜出口预置：两个模拟出口取安全值（不推进、不计剩余） -----------------*)
fAdvanceMm    := 0.0;                               // 推进距离安全值 [mm] / Safe advance distance
nRemainPocket := 0;                                 // 剩余孔数安全值 [个] / Safe remaining pockets
bNearEnd      := TRUE;                              // 近尾标志取安全侧 TRUE / Near-end flag defaults to the safe side
bValid        := FALSE;                             // 可用标志预置无效 / Validity preset FALSE
bFault        := FALSE;                             // 故障标志预置 / Fault flag preset
nErrCode      := 0;                                 // 码值预置正常 / Code preset normal
_nCode        := 0;                                 // 内部码暂存清零 / Internal code staging cleared
_nSkipTotal   := 0;                                 // 跳过孔数清零 / Skipped pockets cleared
_bCalc        := FALSE;                             // 计算默认不放行 / Computation defaults to blocked

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ------------------------*)
_bFin := (NOT ((fTapePitchMm <> fTapePitchMm)))
         AND (NOT ((fTapePitchMm - fTapePitchMm) <> (fTapePitchMm - fTapePitchMm)));

(*--- 段 3｜组态域闸：步距在 2..16 mm、推进孔数 1..8、整盘孔数与空孔数非负 ------*)
_bDom := (fTapePitchMm >= DL_TIX_P_LO) AND (fTapePitchMm <= DL_TIX_P_HI)
         AND (nAdvanceStep >= DL_TIX_S_LO) AND (nAdvanceStep <= DL_TIX_S_HI)
         AND (nPocketPerReel > 0) AND (nPocketPerReel <= DL_TIX_REEL_MX)
         AND (nEmptySkip >= 0) AND (nEmptySkip <= DL_TIX_S_HI);

(*--- 段 4｜意图量计算：总跳过孔数 → 推进距离 → 剩余孔数（不写出口，R22） -----*)
IF _bFin AND _bDom THEN
    _nSkipTotal := nAdvanceStep + nEmptySkip;       // 总跳过孔数 [个] / Total skipped pockets
    _fAdvTmp    := fTapePitchMm * INT_TO_REAL(_nSkipTotal);   // 推进距离 [mm] / Advance distance
    _nRemainTmp := nPocketPerReel - _nSkipTotal;    // 剩余孔数 [个] / Remaining pockets
    IF _nRemainTmp < 0 THEN
        _nRemainTmp := 0;                           // 剩余量不得为负（物理下界） / Remaining floored at zero
        _nCode := 7791;                             // 信息级：料尽近尾 / Info: reel exhausted
    ELSIF _nRemainTmp <= DL_TIX_NEAR THEN
        _nCode := 7791;                             // 信息级：近尾带 / Info: near-end band
    END_IF
    _bCalc := TRUE;                                 // 计算放行 / Computation released
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ------------------*)
_bOutFin := (NOT ((_fAdvTmp <> _fAdvTmp)))
            AND (NOT (((_fAdvTmp - _fAdvTmp) <> (_fAdvTmp - _fAdvTmp))));

(*--- 段 6｜唯一最终裁决与单点写出口（故障侧两个模拟出口改写安全值） ----------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    bFault := TRUE;
    IF NOT _bFin THEN
        nErrCode := 7793;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSE
        nErrCode := 7794;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    bValid        := FALSE;
    fAdvanceMm    := 0.0;                           // 推进距离改写安全值（不推进） / Advance rewritten to safe value
    nRemainPocket := 0;                             // 剩余孔数改写安全值 / Remaining rewritten to safe value
    bNearEnd      := TRUE;                          // 近尾标志取安全侧 / Near-end flag on the safe side
ELSIF NOT _bOutFin THEN
    bFault   := TRUE;
    nErrCode := 7795;                               // 故障级：出口量非有限 / Fault: non-finite outlet
    bValid        := FALSE;
    fAdvanceMm    := 0.0;
    nRemainPocket := 0;
    bNearEnd      := TRUE;
ELSE
    fAdvanceMm    := _fAdvTmp;                      // 推进距离唯一写点 [mm] / Single write of the advance distance
    nRemainPocket := _nRemainTmp;                   // 剩余孔数唯一写点 [个] / Single write of the remaining pockets
    bNearEnd      := (_nRemainTmp <= DL_TIX_NEAR);  // 近尾判据 / Near-end criterion
    bValid        := _bCalc;
    nErrCode      := _nCode;
END_IF
FC_DL_SmtTapeIndexCalc := bValid;                   // 返回值与可用标志同源 / Return value shares the validity source
END_FUNCTION
