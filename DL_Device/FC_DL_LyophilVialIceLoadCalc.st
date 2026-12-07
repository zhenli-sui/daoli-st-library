(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LyophilVialIceLoadCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 西林瓶冰层质量与冷阱负荷估算。两出口：
 *                         ① 冰层质量 —— 由瓶数、单瓶装量、固形物含量与冰密度反算冰层质量，
 *                            是冻干批记录与一次干燥终点判据的基础量；
 *                         ② 冷阱负荷 —— 冰升华需要吸收升华潜热，把冰层质量折算成冷阱
 *                            需承担的功率，用于冷阱压缩机预冷量给定与化霜周期规划。
 *                         工艺背景：一瓶 2 ml 装量、10 % 固形物的 10 ml 西林瓶冰层约 1.8 g，
 *                         一万瓶一批的升华负荷仅 1.4 kW 级，但若冷阱负荷低估 20 %，升华
 *                         速率被迫降档，批周期会拉长数小时且饼块易塌陷。
 * 入参表 (Inputs)       : nVialCount   批内瓶数 [pcs] 典型 10000
 *                         fFillVol     单瓶装量 [ml] 典型 2.0
 *                         fSolidPct    固形物含量 [%] 典型 10.0
 *                         fIceDensity  冰层密度 [kg/m3] 典型 917.0
 * 出参表 (Outputs)      : fIceMass 冰层总质量 [kg] ｜ fCondLoadKw 冷阱负荷 [kW] ｜ bValid
 * 单位 (Units)          : 瓶数 [pcs] ｜ 装量 [ml] ｜ 固形物 [%] ｜ 密度 [kg/m3] ｜
 *                         质量 [kg] ｜ 负荷 [kW] ｜ 升华潜热 [kJ/kg]
 * 手算算例 (Example)    : nVialCount = 10000 pcs，fFillVol = 2.0 ml，fSolidPct = 10.0 %，
 *                         fIceDensity = 917.0 kg/m3
 *                         常数：升华潜热 2834.0 kJ/kg，批升华周期 3600.0 s，1 ml = 1.0E-6 m3
 *                         ① 冰层体积 = 10000 x 2.0 = 20000.0000 ml（固形物 10 % 只影响溶质，
 *                            冻成冰的是全部装量，故不乘固形物占比；折 0.1 ml/瓶 x 917 = 1.83 g/瓶）
 *                         ② 冰层质量 = 20000.0 x 917.0 x 1.0E-6 = 18.3400 kg
 *                         ③ 升华热量 = 18.3400 x 2834.0 = 51975.5600 kJ
 *                         ④ 冷阱负荷 = 51975.5600 / 3600.0 = 14.4377 kW
 *                         ⑤ 两项均在域内 → bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 瓶数为零 / 装量与固形物越域 /
 *                         出口非有限，均置 bValid = FALSE 且两出口改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个实型入参 ∪ 4 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 全部除数为字面常量
 *                         （100.0 / 3600.0），瓶数先做域闸后再参与乘法
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F3 族 24/30
 *============================================================================*)
FUNCTION FC_DL_LyophilVialIceLoadCalc : BOOL
VAR_INPUT
    nVialCount  : UDINT;   // 批内瓶数 [pcs] / Number of vials in the batch [pieces]
    fFillVol    : LREAL;   // 单瓶装量 [ml] / Filling volume per vial [ml]
    fSolidPct   : LREAL;   // 固形物含量 [%] / Solid content [percent]
    fIceDensity : LREAL;   // 冰层密度 [kg/m3] / Ice layer density [kg per m3]
END_VAR
VAR_OUTPUT
    fIceMass   : LREAL;   // 冰层总质量 [kg] / Total ice mass [kg]
    fCondLoadKw: LREAL;   // 冷阱负荷 [kW] / Condenser load [kW]
    bValid     : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fCount    : LREAL := 0.0;  // 瓶数实数副本 [pcs] / Vial count as real [pieces]
    _fIceVol   : LREAL := 0.0;  // 冰层体积 [ml] / Ice volume [ml]
    _fIceMass  : LREAL := 0.0;  // 冰层质量意图 [kg] / Ice mass intent [kg]
    _fHeatKj   : LREAL := 0.0;  // 升华热量 [kJ] / Sublimation heat [kJ]
    _fLoadKw   : LREAL := 0.0;  // 冷阱负荷意图 [kW] / Condenser load intent [kW]
    _bFin      : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom      : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bMid      : BOOL := FALSE; // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut      : BOOL := FALSE; // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_LVI_ML_TO_M3 : LREAL := 1.0E-6;     // ml 转 m3 系数 [m3/ml] / Millilitre to cubic metre
    DL_LVI_H_SUB    : LREAL := 2834.0;     // 冰升华潜热 [kJ/kg] / Sublimation latent heat
    DL_LVI_SEC      : LREAL := 3600.0;     // 批升华周期折算 [s/h] / Seconds per hour
    DL_LVI_PCT      : LREAL := 100.0;      // 百分数换算基数 [%] / Percent conversion base
    DL_LVI_CNT_MAX  : UDINT := 1000000;    // 瓶数量程上限 [pcs] / Vial count ceiling [pieces]
    DL_LVI_VOL_MIN  : LREAL := 0.1;        // 单瓶装量下限 [ml] / Filling volume floor
    DL_LVI_VOL_MAX  : LREAL := 200.0;      // 单瓶装量上限 [ml] / Filling volume ceiling
    DL_LVI_SOL_MIN  : LREAL := 0.5;        // 固形物下限 [%] / Solid content floor
    DL_LVI_SOL_MAX  : LREAL := 100.0;      // 固形物上限 [%] / Solid content ceiling
    DL_LVI_RHO_MIN  : LREAL := 700.0;      // 冰密度下限 [kg/m3] / Ice density floor
    DL_LVI_RHO_MAX  : LREAL := 1000.0;     // 冰密度上限 [kg/m3] / Ice density ceiling
    DL_LVI_MASS_MAX : LREAL := 5000.0;     // 冰层质量量程上限 [kg] / Ice mass ceiling
    DL_LVI_KW_MAX   : LREAL := 2000.0;     // 冷阱负荷量程上限 [kW] / Condenser load ceiling
    DL_LVI_ZERO     : LREAL := 0.0;        // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：冷阱负荷不得以污染值参与压缩机预冷给定（R19） ---*)
fIceMass    := 0.0;   // 冰层质量安全值 [kg] / Safe ice mass
fCondLoadKw := 0.0;   // 冷阱负荷安全值 [kW] / Safe condenser load
bValid      := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fFillVol <> fFillVol) OR ((fFillVol - fFillVol) <> (fFillVol - fFillVol)) THEN _bFin := FALSE; END_IF
IF (fSolidPct <> fSolidPct) OR ((fSolidPct - fSolidPct) <> (fSolidPct - fSolidPct)) THEN _bFin := FALSE; END_IF
IF (fIceDensity <> fIceDensity) OR ((fIceDensity - fIceDensity) <> (fIceDensity - fIceDensity)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：瓶数与三个工艺参数必须落量程 ---*)
_bDom := TRUE;
IF (nVialCount = 0) OR (nVialCount > DL_LVI_CNT_MAX) THEN _bDom := FALSE; END_IF
IF (fFillVol < DL_LVI_VOL_MIN) OR (fFillVol > DL_LVI_VOL_MAX) THEN _bDom := FALSE; END_IF
IF (fSolidPct < DL_LVI_SOL_MIN) OR (fSolidPct > DL_LVI_SOL_MAX) THEN _bDom := FALSE; END_IF
IF (fIceDensity < DL_LVI_RHO_MIN) OR (fIceDensity > DL_LVI_RHO_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：瓶数显式转实数，冰层体积与质量（整数跨型只用标准转换） ---*)
_fCount   := UDINT_TO_LREAL(nVialCount);                       // 标准转换函数，禁裸赋值
_fIceVol  := _fCount * fFillVol;                               // 冰层即全部冻结装量，不乘固形物占比
_fIceMass := _fIceVol * fIceDensity * DL_LVI_ML_TO_M3;         // 乘常量 1.0E-6
_fIceMass := LIMIT(DL_LVI_ZERO, _fIceMass, DL_LVI_MASS_MAX);

(*--- 段 4｜意图计算二：升华热量与冷阱负荷 ---*)
_fHeatKj := _fIceMass * DL_LVI_H_SUB;         // 乘常量 2834.0
_fLoadKw := _fHeatKj / DL_LVI_SEC;            // 除数常量 3600.0
_fLoadKw := LIMIT(DL_LVI_ZERO, _fLoadKw, DL_LVI_KW_MAX);

(*--- 段 5｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fCount <> _fCount) OR ((_fCount - _fCount) <> (_fCount - _fCount)) THEN _bMid := FALSE; END_IF
IF (_fIceVol <> _fIceVol) OR ((_fIceVol - _fIceVol) <> (_fIceVol - _fIceVol)) THEN _bMid := FALSE; END_IF
IF (_fIceMass <> _fIceMass) OR ((_fIceMass - _fIceMass) <> (_fIceMass - _fIceMass)) THEN _bMid := FALSE; END_IF
IF (_fHeatKj <> _fHeatKj) OR ((_fHeatKj - _fHeatKj) <> (_fHeatKj - _fHeatKj)) THEN _bMid := FALSE; END_IF
IF (_fLoadKw <> _fLoadKw) OR ((_fLoadKw - _fLoadKw) <> (_fLoadKw - _fLoadKw)) THEN _bMid := FALSE; END_IF

(*--- 段 6｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fIceMass <> _fIceMass) OR ((_fIceMass - _fIceMass) <> (_fIceMass - _fIceMass)) THEN _bOut := FALSE; END_IF
IF (_fLoadKw <> _fLoadKw) OR ((_fLoadKw - _fLoadKw) <> (_fLoadKw - _fLoadKw)) THEN _bOut := FALSE; END_IF

(*--- 段 7｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fIceMass    := LIMIT(DL_LVI_ZERO, _fIceMass, DL_LVI_MASS_MAX);   // 冰层质量限幅下发
    fCondLoadKw := LIMIT(DL_LVI_ZERO, _fLoadKw, DL_LVI_KW_MAX);      // 冷阱负荷限幅下发
    bValid      := TRUE;                                            // 本拍结果可信
    FC_DL_LyophilVialIceLoadCalc := TRUE;                           // 返回值同步置 TRUE
ELSE
    fIceMass    := 0.0;   // 故障安全值：质量报零 [kg] / Fail-safe zero
    fCondLoadKw := 0.0;   // 故障安全值：负荷报零，预冷按上限保守给定 [kW] / Fail-safe zero
    bValid      := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_LyophilVialIceLoadCalc := FALSE;                          // 返回值同步置 FALSE
END_IF;
END_FUNCTION
