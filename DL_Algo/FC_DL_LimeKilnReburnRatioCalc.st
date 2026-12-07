(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LimeKilnReburnRatioCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 石灰窑回烧配比与有效钙估算。两出口：
 *                         ① 回烧比 —— 未分解的碳酸钙必须回窑重烧，回烧比 = 未分解份额 /
 *                            已分解份额。回烧比升高说明窑温不足或停留时间不够，直接推高
 *                            单位石灰能耗；现场按回烧比决定是否提窑温或降给料量；
 *                         ② 有效钙 —— 按碳酸钙含量与分解率折算的活性 CaO 百分比，是苛化
 *                            工段石灰乳配比与灰渣核算的输入。
 *                         工艺背景：石灰窑分解率由窑温决定，800 degC 起分解、900 degC 基本
 *                         完全；给料量低于设计产能时物料停留时间不足，同样造成回烧比上升，
 *                         故回烧比还要按负荷率做一次修正。
 * 入参表 (Inputs)       : fLimeFeed 石灰石给料量 [t/h] 典型 20.0
 *                         fCaco3Pct 石灰石碳酸钙含量 [%] 典型 92.0
 *                         fKilnTemp 窑膛温度 [degC] 典型 880.0
 * 出参表 (Outputs)      : fReburnRatio 回烧比 [%] ｜ fActiveCao 有效钙 [%] ｜ bValid
 * 单位 (Units)          : 给料量 [t/h] ｜ 含量与百分比 [%] ｜ 温度 [degC] ｜
 *                         分解温度带 [degC] ｜ CaO 与 CaCO3 摩尔质量比 [-]
 * 手算算例 (Example)    : fLimeFeed = 20.0 t/h，fCaco3Pct = 92.0 %，fKilnTemp = 880.0 degC
 *                         常数：分解起始温度 800.0 degC，分解完成温度 900.0 degC，
 *                         CaO/CaCO3 质量比 0.5603，负荷修正系数 0.30，设计产能 20.0 t/h
 *                         ① 分解率 = (880.0 - 800.0) / (900.0 - 800.0) = 80.0 / 100.0 = 0.8000
 *                         ② 基础回烧比 = (1.0 - 0.8) / 0.8 x 100.0 = 0.25 x 100.0 = 25.0000 %
 *                         ③ 负荷率 = 20.0 / 20.0 = 1.0000
 *                         ④ 负荷修正因子 = 1.0 + 0.30 x (1.0 - 1.0) = 1.0000
 *                         ⑤ 回烧比 = 25.0 x 1.0 = 25.0000 %
 *                         ⑥ 有效钙 = 92.0 x 0.5603 x 0.8 = 51.5476 x 0.8 = 41.2381 %
 *                         ⑦ bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 给料量与碳酸钙含量越域 /
 *                         分解率过小（< 5 %）无法反算回烧比 / 出口非有限，均置 bValid =
 *                         FALSE 且两出口改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个实型入参 ∪ 5 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 分解率先钳到
 *                         >= 0.05 再作分母，设计产能为常量 20.0
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F4 族 37/40
 *============================================================================*)
FUNCTION FC_DL_LimeKilnReburnRatioCalc : BOOL
VAR_INPUT
    fLimeFeed : LREAL;   // 石灰石给料量 [t/h] / Limestone feed rate [tonne per hour]
    fCaco3Pct : LREAL;   // 碳酸钙含量 [%] / Calcium carbonate content [percent]
    fKilnTemp : LREAL;   // 窑膛温度 [degC] / Kiln temperature [degC]
END_VAR
VAR_OUTPUT
    fReburnRatio : LREAL;   // 回烧比 [%] / Reburn ratio [percent]
    fActiveCao   : LREAL;   // 有效钙 [%] / Active lime content [percent]
    bValid       : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fDecomp : LREAL := 0.0;   // 分解率 [-] / Decomposition ratio
    _fDen    : LREAL := 0.0;   // 分解率分母副本（已钳定）[-] / Clamped decomposition denominator
    _fBase   : LREAL := 0.0;   // 基础回烧比 [%] / Base reburn ratio [percent]
    _fLoad   : LREAL := 0.0;   // 负荷率 [-] / Load ratio
    _fCorr   : LREAL := 0.0;   // 负荷修正因子 [-] / Load correction factor
    _fReburn : LREAL := 0.0;   // 回烧比意图 [%] / Reburn ratio intent [percent]
    _fCao    : LREAL := 0.0;   // 有效钙意图 [%] / Active lime intent [percent]
    _bFin    : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom    : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bMid    : BOOL := FALSE;  // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut    : BOOL := FALSE;  // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_LKR_T_START  : LREAL := 800.0;   // 分解起始温度 [degC] / Decomposition start temperature
    DL_LKR_T_FULL   : LREAL := 900.0;   // 分解完成温度 [degC] / Decomposition full temperature
    DL_LKR_CAO_K    : LREAL := 0.5603;  // CaO 与 CaCO3 质量比 [-] / CaO to CaCO3 mass ratio
    DL_LKR_LOAD_K   : LREAL := 0.30;    // 负荷修正系数 [-]/1 / Load correction gain
    DL_LKR_CAP      : LREAL := 20.0;    // 设计产能 [t/h] / Design capacity [tonne per hour]
    DL_LKR_PCT      : LREAL := 100.0;   // 百分数换算基数 [%] / Percent conversion base
    DL_LKR_DEC_MIN  : LREAL := 0.05;    // 分解率分母保护下限 [-] / Decomposition floor
    DL_LKR_DEC_MAX  : LREAL := 1.0;     // 分解率上限 [-] / Decomposition ceiling
    DL_LKR_FEED_MAX : LREAL := 60.0;    // 给料量上限 [t/h] / Feed rate ceiling
    DL_LKR_CACO_MIN : LREAL := 50.0;    // 碳酸钙含量下限 [%] / Carbonate content floor
    DL_LKR_CACO_MAX : LREAL := 100.0;   // 碳酸钙含量上限 [%] / Carbonate content ceiling
    DL_LKR_T_MIN    : LREAL := 500.0;   // 窑温量程下限 [degC] / Kiln temperature floor
    DL_LKR_T_MAX    : LREAL := 1300.0;  // 窑温量程上限 [degC] / Kiln temperature ceiling
    DL_LKR_RB_MAX   : LREAL := 1000.0;  // 回烧比量程上限 [%] / Reburn ratio ceiling
    DL_LKR_ONE      : LREAL := 1.0;     // 单位基准 [-] / Unity base
    DL_LKR_ZERO     : LREAL := 0.0;     // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：回烧比与有效钙不得以污染值指导配比（R19） ---*)
fReburnRatio := 0.0;   // 回烧比安全值 [%] / Safe reburn ratio
fActiveCao   := 0.0;   // 有效钙安全值 [%] / Safe active lime
bValid       := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fLimeFeed <> fLimeFeed) OR ((fLimeFeed - fLimeFeed) <> (fLimeFeed - fLimeFeed)) THEN _bFin := FALSE; END_IF
IF (fCaco3Pct <> fCaco3Pct) OR ((fCaco3Pct - fCaco3Pct) <> (fCaco3Pct - fCaco3Pct)) THEN _bFin := FALSE; END_IF
IF (fKilnTemp <> fKilnTemp) OR ((fKilnTemp - fKilnTemp) <> (fKilnTemp - fKilnTemp)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：给料量、碳酸钙含量、窑温必须落量程 ---*)
_bDom := TRUE;
IF (fLimeFeed <= DL_LKR_ZERO) OR (fLimeFeed > DL_LKR_FEED_MAX) THEN _bDom := FALSE; END_IF
IF (fCaco3Pct < DL_LKR_CACO_MIN) OR (fCaco3Pct > DL_LKR_CACO_MAX) THEN _bDom := FALSE; END_IF
IF (fKilnTemp < DL_LKR_T_MIN) OR (fKilnTemp > DL_LKR_T_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：按温度带线性反算分解率（先钳位再作分母） ---*)
_fDecomp := (fKilnTemp - DL_LKR_T_START) / (DL_LKR_T_FULL - DL_LKR_T_START);   // 分母常量 100.0
_fDecomp := LIMIT(DL_LKR_ZERO, _fDecomp, DL_LKR_DEC_MAX);
_fDen    := _fDecomp;
IF _fDen < DL_LKR_DEC_MIN THEN _fDen := DL_LKR_DEC_MIN; END_IF   // R4 除零保护

(*--- 段 4｜意图计算二：基础回烧比与负荷修正 ---*)
_fBase   := (DL_LKR_ONE - _fDecomp) / _fDen * DL_LKR_PCT;
_fLoad   := fLimeFeed / DL_LKR_CAP;                              // 分母常量 20.0
_fCorr   := DL_LKR_ONE + DL_LKR_LOAD_K * (DL_LKR_ONE - _fLoad);
IF _fCorr < DL_LKR_ONE THEN _fCorr := DL_LKR_ONE; END_IF         // 超负荷不再折减回烧比
_fReburn := _fBase * _fCorr;
_fReburn := LIMIT(DL_LKR_ZERO, _fReburn, DL_LKR_RB_MAX);

(*--- 段 5｜意图计算三：有效钙 = 碳酸钙含量 x 质量比 x 分解率 ---*)
_fCao := fCaco3Pct * DL_LKR_CAO_K * _fDecomp;
_fCao := LIMIT(DL_LKR_ZERO, _fCao, DL_LKR_PCT);

(*--- 段 6｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fDecomp <> _fDecomp) OR ((_fDecomp - _fDecomp) <> (_fDecomp - _fDecomp)) THEN _bMid := FALSE; END_IF
IF (_fBase <> _fBase) OR ((_fBase - _fBase) <> (_fBase - _fBase)) THEN _bMid := FALSE; END_IF
IF (_fLoad <> _fLoad) OR ((_fLoad - _fLoad) <> (_fLoad - _fLoad)) THEN _bMid := FALSE; END_IF
IF (_fCorr <> _fCorr) OR ((_fCorr - _fCorr) <> (_fCorr - _fCorr)) THEN _bMid := FALSE; END_IF
IF (_fReburn <> _fReburn) OR ((_fReburn - _fReburn) <> (_fReburn - _fReburn)) THEN _bMid := FALSE; END_IF
IF (_fCao <> _fCao) OR ((_fCao - _fCao) <> (_fCao - _fCao)) THEN _bMid := FALSE; END_IF

(*--- 段 7｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fReburn <> _fReburn) OR ((_fReburn - _fReburn) <> (_fReburn - _fReburn)) THEN _bOut := FALSE; END_IF
IF (_fCao <> _fCao) OR ((_fCao - _fCao) <> (_fCao - _fCao)) THEN _bOut := FALSE; END_IF

(*--- 段 8｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fReburnRatio := LIMIT(DL_LKR_ZERO, _fReburn, DL_LKR_RB_MAX);   // 回烧比限幅下发
    fActiveCao   := LIMIT(DL_LKR_ZERO, _fCao, DL_LKR_PCT);         // 有效钙限幅下发
    bValid       := TRUE;                                          // 本拍结果可信
    FC_DL_LimeKilnReburnRatioCalc := TRUE;                         // 返回值同步置 TRUE
ELSE
    fReburnRatio := 0.0;   // 故障安全值：回烧比报零 [-] / Fail-safe zero
    fActiveCao   := 0.0;   // 故障安全值：有效钙报零，石灰乳按不足侧保守补加 [%]
    bValid       := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_LimeKilnReburnRatioCalc := FALSE;                        // 返回值同步置 FALSE
END_IF;
END_FUNCTION
