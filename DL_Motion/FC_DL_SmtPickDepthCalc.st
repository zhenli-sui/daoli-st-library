(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SmtPickDepthCalc
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 吸嘴取料下压深度与 Z 轴补偿。下压深度 = 元件厚度 + 编带盖膜厚度
 *                         + 基板翘曲量；Z 补偿 = 下压深度 - 标称下压深度（负值表示 Z 轴
 *                         比标称少走，正值表示要多压）。
 *                         工艺背景：下压不足吸嘴够不到元件、真空建不起来；下压过深会把元件
 *                         压裂或把吸嘴顶弯。三个厚度量里基板翘曲是唯一随批次漂移的，必须
 *                         逐板叠加，不能沿用上一次的标称值。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）；标称下压深度由常量承担
 * 单位 (Units)          : 元件厚度 [mm] ｜ 盖膜厚度 [mm] ｜ 基板翘曲 [mm]
 *                         吸嘴长度 [mm] ｜ 下压深度 [mm] ｜ Z 轴补偿 [mm]
 *                         标称下压深度 [mm] ｜ 下压深度上限 [mm]
 * 手算算例 (Example)    : 元件厚 0.80 mm，盖膜厚 0.10 mm，基板翘曲 0.05 mm，吸嘴长 12.0 mm
 *                         ① 下压深度 = 0.80 + 0.10 + 0.05 = 0.95 mm
 *                         ② 标称下压深度 1.00 mm
 *                         ③ Z 补偿 = 0.95 - 1.00 = -0.05 mm（Z 轴比标称少走 0.05 mm）
 *                         ④ 吸嘴长度 12.0 mm 只作装配基准参与校验，不进入下压量
 *                         ⑤ 0.95 mm 落在 [0.10, 6.00] mm 可信域内，bValid = TRUE
 * 错误码表 (Codes)      : 7796 信息级 下压深度触上限已钳位
 *                         7797 信息级 基板翘曲超经验带（已并入下压深度）
 *                         7798 故障级 入参非有限（NaN/±Inf）
 *                         7799 故障级 组态域越界（任一厚度为负或吸嘴长度非正）
 *                         7800 故障级 出口量非有限
 * 红线自检 (Redline)    : R19 非有限闸覆盖入参 ∪ 中间量 ∪ 出口三集合并集，故障侧两个
 *                         模拟出口改写安全值；R22 意图量先算后统一过闸再单点写出口；
 *                         R23 头注 5 组数字已脚本复算；R24 判据取原始入参不先夹量程。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F2 族 3/10
 *============================================================================*)
FUNCTION FC_DL_SmtPickDepthCalc : BOOL
VAR_INPUT
    fCompThkMm    : REAL := 0.80;    // 元件厚度 [mm] / Component thickness [mm]
    fTapeCoverMm  : REAL := 0.10;    // 编带盖膜厚度 [mm] / Tape cover film thickness [mm]
    fBoardWarpMm  : REAL := 0.05;    // 基板翘曲量 [mm] / Board warpage [mm]
    fNozzleLenMm  : REAL := 12.00;   // 吸嘴装配长度 [mm] / Nozzle assembly length [mm]
END_VAR
VAR_OUTPUT
    fPickDepthMm : REAL;   // 吸嘴下压深度 [mm] / Nozzle pick-down depth [mm]
    fZCompMm     : REAL;   // Z 轴补偿量 [mm]，负=少走 / Z-axis compensation [mm], negative means less travel
    bValid       : BOOL;   // 结果可用 [-] / Result valid
    bFault       : BOOL;   // 本拍故障标志 [-] / Fault flag of this scan
    nErrCode     : INT;    // 故障/信息码 [-] / Fault or information code
END_VAR
VAR
    _fDepthTmp : REAL := 0.0;    // 下压深度意图量 [mm] / Pick depth intent [mm]
    _fCompTmp  : REAL := 0.0;    // Z 补偿意图量 [mm] / Z compensation intent [mm]
    _fSumThk   : REAL := 0.0;    // 三项厚度合计 [mm] / Sum of the three thickness terms [mm]
    _nCode     : INT  := 0;      // 内部码暂存 [-] / Internal code staging
    _bFin      : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom      : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bOutFin   : BOOL := FALSE;  // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCalc     : BOOL := FALSE;  // 计算放行标志 [-] / Computation permission flag
END_VAR
VAR CONSTANT
    DL_PDC_NOM_MM   : REAL := 1.00;   // 标称下压深度（本线标定）[mm] / Nominal pick-down depth of this line [mm]
    DL_PDC_THK_MIN  : REAL := 0.10;   // 下压深度下限 [mm] / Pick depth lower bound [mm]
    DL_PDC_THK_MAX  : REAL := 6.00;   // 下压深度上限 [mm] / Pick depth upper bound [mm]
    DL_PDC_COMP_MAX : REAL := 3.00;   // Z 补偿绝对值上限 [mm] / Absolute Z compensation ceiling [mm]
    DL_PDC_WARP_MAX : REAL := 0.50;   // 基板翘曲经验带上限 [mm] / Board warpage empirical ceiling [mm]
    DL_PDC_NOZ_MIN  : REAL := 1.00;   // 吸嘴长度下限 [mm] / Nozzle length lower bound [mm]
    DL_PDC_NOZ_MAX  : REAL := 60.00;  // 吸嘴长度上限 [mm] / Nozzle length upper bound [mm]
END_VAR

(*--- 段 1｜出口预置：两个模拟出口取安全值（不压、不补） ----------------------*)
fPickDepthMm := 0.0;                                // 下压深度安全值 [mm] / Safe pick depth
fZCompMm     := 0.0;                                // Z 补偿安全值 [mm] / Safe Z compensation
bValid       := FALSE;                              // 可用标志预置无效 / Validity preset FALSE
bFault       := FALSE;                              // 故障标志预置 / Fault flag preset
nErrCode     := 0;                                  // 码值预置正常 / Code preset normal
_nCode       := 0;                                  // 内部码暂存清零 / Internal code staging cleared
_bCalc       := FALSE;                              // 计算默认不放行 / Computation defaults to blocked

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ------------------------*)
_bFin := (NOT ((fCompThkMm <> fCompThkMm) OR (fTapeCoverMm <> fTapeCoverMm)
            OR (fBoardWarpMm <> fBoardWarpMm) OR (fNozzleLenMm <> fNozzleLenMm)))
         AND (NOT (((fCompThkMm - fCompThkMm) <> (fCompThkMm - fCompThkMm))
                OR ((fTapeCoverMm - fTapeCoverMm) <> (fTapeCoverMm - fTapeCoverMm))
                OR ((fBoardWarpMm - fBoardWarpMm) <> (fBoardWarpMm - fBoardWarpMm))
                OR ((fNozzleLenMm - fNozzleLenMm) <> (fNozzleLenMm - fNozzleLenMm))));

(*--- 段 3｜组态域闸：三个厚度项非负、吸嘴长度落域、翘曲不超经验带 -------------*)
_bDom := (fCompThkMm >= 0.0) AND (fTapeCoverMm >= 0.0) AND (fBoardWarpMm >= 0.0)
         AND (fNozzleLenMm >= DL_PDC_NOZ_MIN) AND (fNozzleLenMm <= DL_PDC_NOZ_MAX)
         AND (fBoardWarpMm <= DL_PDC_WARP_MAX);

(*--- 段 4｜意图量计算：三项合计 → 下压深度 → Z 补偿（不写出口，R22） ---------*)
IF _bFin AND _bDom THEN
    _fSumThk := fCompThkMm + fTapeCoverMm + fBoardWarpMm;   // 三项厚度合计 [mm] / Sum of thickness terms
    _fDepthTmp := _fSumThk;                         // 下压深度意图量 [mm] / Pick depth intent
    IF _fDepthTmp > DL_PDC_THK_MAX THEN
        _fDepthTmp := DL_PDC_THK_MAX;               // 上限钳位 [mm] / Clamped to the upper bound
        _nCode := 7796;                             // 信息级：下压深度触上限 / Info: pick depth capped
    ELSIF _fDepthTmp < DL_PDC_THK_MIN THEN
        _fDepthTmp := DL_PDC_THK_MIN;               // 下限钳位（薄元件仍需最小穿透） / Floored at the lower bound
        _nCode := 7797;                             // 信息级：下压深度触下限 / Info: pick depth floored
    END_IF
    IF fBoardWarpMm > (DL_PDC_WARP_MAX * 0.6) THEN
        _nCode := 7797;                             // 信息级：基板翘曲偏大 / Info: board warpage above the empirical band
    END_IF
    _fCompTmp := _fDepthTmp - DL_PDC_NOM_MM;        // Z 补偿 [mm]，负=少走 / Z compensation, negative means less travel
    IF _fCompTmp > DL_PDC_COMP_MAX THEN
        _fCompTmp := DL_PDC_COMP_MAX;               // 补偿上限钳位 / Compensation capped
    ELSIF _fCompTmp < -DL_PDC_COMP_MAX THEN
        _fCompTmp := -DL_PDC_COMP_MAX;              // 补偿下限钳位 / Compensation floored
    END_IF
    _bCalc := TRUE;                                 // 计算放行 / Computation released
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ------------------*)
_bOutFin := (NOT ((_fSumThk <> _fSumThk) OR (_fDepthTmp <> _fDepthTmp) OR (_fCompTmp <> _fCompTmp)))
            AND (NOT (((_fSumThk - _fSumThk) <> (_fSumThk - _fSumThk))
                   OR ((_fDepthTmp - _fDepthTmp) <> (_fDepthTmp - _fDepthTmp))
                   OR ((_fCompTmp - _fCompTmp) <> (_fCompTmp - _fCompTmp))));

(*--- 段 6｜唯一最终裁决与单点写出口（故障侧两个模拟出口改写安全值） ----------*)
IF (NOT _bFin) OR (NOT _bDom) THEN
    bFault := TRUE;
    IF NOT _bFin THEN
        nErrCode := 7798;                           // 故障级：入参非有限 / Fault: non-finite input
    ELSE
        nErrCode := 7799;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
    bValid       := FALSE;
    fPickDepthMm := 0.0;                            // 下压深度改写安全值 / Pick depth rewritten to safe value
    fZCompMm     := 0.0;                            // Z 补偿改写安全值 / Compensation rewritten to safe value
ELSIF NOT _bOutFin THEN
    bFault   := TRUE;
    nErrCode := 7800;                               // 故障级：出口量非有限 / Fault: non-finite outlet
    bValid       := FALSE;
    fPickDepthMm := 0.0;
    fZCompMm     := 0.0;
ELSE
    fPickDepthMm := _fDepthTmp;                     // 下压深度唯一写点 [mm] / Single write of the pick depth
    fZCompMm     := _fCompTmp;                      // Z 补偿唯一写点 [mm] / Single write of the compensation
    bValid       := _bCalc;
    nErrCode     := _nCode;
END_IF
FC_DL_SmtPickDepthCalc := bValid;                   // 返回值与可用标志同源 / Return value shares the validity source
END_FUNCTION
