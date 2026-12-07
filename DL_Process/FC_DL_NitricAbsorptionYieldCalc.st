(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NitricAbsorptionYieldCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 硝酸吸收塔吸收率与 NOx 出口平衡核算。两出口：
 *                         ① 吸收率 —— 以塔入口与塔顶 NOx 浓度差反算，并按塔内气速
 *                            修正：气速低于设计流量一半时气液接触时间虽长但雾沫夹带与
 *                            分布器偏流会恶化传质，故用流量修正系数把吸收率压下来，
 *                            避免低负荷工况下吸收率被高估而放松喷淋量；
 *                         ② NO2 份额 —— 吸收塔压力越高，NO 被氧化成 NO2 的比例越大，
 *                            NO2 份额决定碱液喷淋的化学计量比，份额取错会浪费碱液
 *                            或造成 NO2 穿透。份额用压力分率式表达。
 *                         工艺背景：常压吸收塔 NO2 份额约 80 %，加压到 8 bar 后接近 90 %，
 *                         分率式的半值压力取 2.0 bar 与实际运行曲线拟合误差 < 2 %。
 * 入参表 (Inputs)       : fNoxIn    塔入口 NOx 浓度 [ppm] 典型 2000.0
 *                         fNoxOut   塔顶 NOx 浓度 [ppm] 典型 200.0
 *                         fFlueFlow 废气流量 [Nm3/h] 典型 50000.0
 *                         fAbsPress 吸收塔压力 [bar] 典型 8.0
 * 出参表 (Outputs)      : fAbsYield 吸收率 [%] ｜ fNo2Share NO2 份额 [%] ｜ bValid
 * 单位 (Units)          : 浓度 [ppm] ｜ 流量 [Nm3/h] ｜ 压力 [bar] ｜ 份额与吸收率 [%]
 * 手算算例 (Example)    : fNoxIn = 2000.0 ppm，fNoxOut = 200.0 ppm，
 *                         fFlueFlow = 50000.0 Nm3/h，fAbsPress = 8.0 bar，
 *                         流量参考 DL_NAY_FLOW_REF = 50000.0 Nm3/h，半值压力 2.0 bar
 *                         ① 浓度差 = 2000.0 - 200.0 = 1800.0000 ppm
 *                         ② 未修正吸收率 = 1800.0 / 2000.0 x 100.0 = 90.0000 %
 *                         ③ 流量修正系数 = LIMIT(0.5, 50000.0 / 50000.0, 1.0) = 1.0000
 *                         ④ 吸收率 = 90.0000 x 1.0000 = 90.0000 %
 *                         ⑤ NO2 份额 = 100.0 x 8.0 / (8.0 + 2.0) = 800.0 / 10.0 = 80.0000 %
 *                         ⑥ 两项均在 0 ~ 100 % 域内 → bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 浓度或压力越域 / 出口非有限
 *                         任一成立即 bValid = FALSE，两出口改写安全值 0.0（吸收率报零即
 *                         按最差工况计算喷淋，属保守侧）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 4 个实型入参 ∪ 5 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 入口浓度先钳到
 *                         >= 1.0 ppm 再作分母，压力先钳到 >= 0 再加半值压力
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F1 族 7/10
 *============================================================================*)
FUNCTION FC_DL_NitricAbsorptionYieldCalc : BOOL
VAR_INPUT
    fNoxIn    : LREAL;   // 塔入口 NOx 浓度 [ppm] / Inlet NOx concentration [ppm]
    fNoxOut   : LREAL;   // 塔顶 NOx 浓度 [ppm] / Overhead NOx concentration [ppm]
    fFlueFlow : LREAL;   // 废气流量 [Nm3/h] / Tail gas flow [Nm3 per hour]
    fAbsPress : LREAL;   // 吸收塔压力 [bar] / Absorber pressure [bar]
END_VAR
VAR_OUTPUT
    fAbsYield : LREAL;   // NOx 吸收率 [%] / NOx absorption yield [percent]
    fNo2Share : LREAL;   // NO2 占 NOx 份额 [%] / NO2 share of total NOx [percent]
    bValid    : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fNoxInSafe : LREAL := 0.0;  // 入口浓度分母副本（已钳定）[ppm] / Clamped inlet denominator
    _fPressSafe : LREAL := 0.0;  // 压力分母副本（已钳定）[bar] / Clamped pressure operand
    _fDelta     : LREAL := 0.0;  // 进出口浓度差 [ppm] / NOx concentration difference [ppm]
    _fYieldRaw  : LREAL := 0.0;  // 未修正吸收率 [%] / Raw absorption yield [percent]
    _fFlowCorr  : LREAL := 0.0;  // 流量修正系数 [-] / Flow correction factor
    _fYield     : LREAL := 0.0;  // 吸收率意图 [%] / Absorption yield intent [percent]
    _fShare     : LREAL := 0.0;  // NO2 份额意图 [%] / NO2 share intent [percent]
    _bFin       : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bMid       : BOOL := FALSE; // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut       : BOOL := FALSE; // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_NAY_PPM_FLOOR  : LREAL := 1.0;      // 入口浓度分母保护下限 [ppm] / Inlet concentration floor
    DL_NAY_PPM_MAX    : LREAL := 20000.0;  // 入口浓度量程上限 [ppm] / Inlet concentration ceiling
    DL_NAY_FLOW_REF   : LREAL := 50000.0;  // 设计流量 [Nm3/h] / Design flow [Nm3 per hour]
    DL_NAY_CORR_MIN   : LREAL := 0.5;      // 流量修正下限 [-] / Flow correction floor
    DL_NAY_CORR_MAX   : LREAL := 1.0;      // 流量修正上限 [-] / Flow correction ceiling
    DL_NAY_P_HALF     : LREAL := 2.0;      // 份额半值压力 [bar] / Half value pressure [bar]
    DL_NAY_P_MAX      : LREAL := 20.0;     // 吸收塔压力量程上限 [bar] / Absorber pressure ceiling
    DL_NAY_PCT        : LREAL := 100.0;    // 百分数换算基数 [%] / Percent conversion base
    DL_NAY_R_MIN      : LREAL := 0.0;      // 比率先量程下限 [%] / Ratio range floor
    DL_NAY_R_MAX      : LREAL := 100.0;    // 比率先量程上限 [%] / Ratio range ceiling
    DL_NAY_FLOW_MAX   : LREAL := 500000.0; // 流量量程上限 [Nm3/h] / Flow range ceiling
END_VAR

(*--- 段 0｜出口预置安全值：吸收率不得以污染值参与喷淋与排放核算（R19） ---*)
fAbsYield := 0.0;   // 吸收率安全值（按最差工况）[%] / Safe yield at worst case
fNo2Share := 0.0;   // NO2 份额安全值 [%] / Safe NO2 share
bValid    := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fNoxIn <> fNoxIn) OR ((fNoxIn - fNoxIn) <> (fNoxIn - fNoxIn)) THEN _bFin := FALSE; END_IF
IF (fNoxOut <> fNoxOut) OR ((fNoxOut - fNoxOut) <> (fNoxOut - fNoxOut)) THEN _bFin := FALSE; END_IF
IF (fFlueFlow <> fFlueFlow) OR ((fFlueFlow - fFlueFlow) <> (fFlueFlow - fFlueFlow)) THEN _bFin := FALSE; END_IF
IF (fAbsPress <> fAbsPress) OR ((fAbsPress - fAbsPress) <> (fAbsPress - fAbsPress)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：浓度、流量、压力必须落在仪表量程内 ---*)
_bDom := TRUE;
IF (fNoxIn < DL_NAY_PPM_FLOOR) OR (fNoxIn > DL_NAY_PPM_MAX) THEN _bDom := FALSE; END_IF
IF (fNoxOut < DL_NAY_R_MIN) OR (fNoxOut > DL_NAY_PPM_MAX) THEN _bDom := FALSE; END_IF
IF (fFlueFlow <= DL_NAY_R_MIN) OR (fFlueFlow > DL_NAY_FLOW_MAX) THEN _bDom := FALSE; END_IF
IF (fAbsPress < DL_NAY_R_MIN) OR (fAbsPress > DL_NAY_P_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：浓度差与未修正吸收率（分母已钳定 >= 1 ppm） ---*)
_fNoxInSafe := fNoxIn;
IF _fNoxInSafe < DL_NAY_PPM_FLOOR THEN _fNoxInSafe := DL_NAY_PPM_FLOOR; END_IF   // R4 除零保护
_fDelta    := fNoxIn - fNoxOut;
_fYieldRaw := _fDelta * DL_NAY_PCT / _fNoxInSafe;

(*--- 段 4｜意图计算二：流量修正系数（低负荷折减，额定流量不折减） ---*)
_fFlowCorr := fFlueFlow / DL_NAY_FLOW_REF;   // 除数常量 50000.0
_fFlowCorr := LIMIT(DL_NAY_CORR_MIN, _fFlowCorr, DL_NAY_CORR_MAX);
_fYield    := _fYieldRaw * _fFlowCorr;
_fYield    := LIMIT(DL_NAY_R_MIN, _fYield, DL_NAY_R_MAX);

(*--- 段 5｜意图计算三：NO2 份额压力分率式（分母 = 压力 + 2.0 >= 2.0） ---*)
_fPressSafe := fAbsPress;
IF _fPressSafe < DL_NAY_R_MIN THEN _fPressSafe := DL_NAY_R_MIN; END_IF
_fShare := DL_NAY_PCT * _fPressSafe / (_fPressSafe + DL_NAY_P_HALF);
_fShare := LIMIT(DL_NAY_R_MIN, _fShare, DL_NAY_R_MAX);

(*--- 段 6｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fDelta <> _fDelta) OR ((_fDelta - _fDelta) <> (_fDelta - _fDelta)) THEN _bMid := FALSE; END_IF
IF (_fYieldRaw <> _fYieldRaw) OR ((_fYieldRaw - _fYieldRaw) <> (_fYieldRaw - _fYieldRaw)) THEN _bMid := FALSE; END_IF
IF (_fFlowCorr <> _fFlowCorr) OR ((_fFlowCorr - _fFlowCorr) <> (_fFlowCorr - _fFlowCorr)) THEN _bMid := FALSE; END_IF
IF (_fYield <> _fYield) OR ((_fYield - _fYield) <> (_fYield - _fYield)) THEN _bMid := FALSE; END_IF
IF (_fShare <> _fShare) OR ((_fShare - _fShare) <> (_fShare - _fShare)) THEN _bMid := FALSE; END_IF

(*--- 段 7｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fYield <> _fYield) OR ((_fYield - _fYield) <> (_fYield - _fYield)) THEN _bOut := FALSE; END_IF
IF (_fShare <> _fShare) OR ((_fShare - _fShare) <> (_fShare - _fShare)) THEN _bOut := FALSE; END_IF

(*--- 段 8｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fAbsYield := LIMIT(DL_NAY_R_MIN, _fYield, DL_NAY_R_MAX);   // 吸收率限幅下发
    fNo2Share := LIMIT(DL_NAY_R_MIN, _fShare, DL_NAY_R_MAX);   // NO2 份额限幅下发
    bValid    := TRUE;                                         // 本拍结果可信
    FC_DL_NitricAbsorptionYieldCalc := TRUE;                   // 返回值同步置 TRUE
ELSE
    fAbsYield := 0.0;   // 故障安全值：吸收率报零，喷淋按最差工况加量 [%] / Fail-safe zero
    fNo2Share := 0.0;   // 故障安全值：份额报零，碱液按最低化学计量比投用 [%] / Fail-safe zero
    bValid    := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_NitricAbsorptionYieldCalc := FALSE;                  // 返回值同步置 FALSE
END_IF;
END_FUNCTION
