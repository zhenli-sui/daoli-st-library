(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LngBogRateCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : BOG（蒸发气）产生量估算，三股来源相加：
 *                         ① 漏热项 —— 通过绝热层侵入的热量使部分 LNG 蒸发，用容积与
 *                            环境温差折算热功率，再除以汽化潜热得到气体量；
 *                         ② 卸料闪蒸项 —— 槽车来液温度压力高于储罐，进罐瞬间闪蒸，
 *                            闪蒸率与进液量、闪蒸百分比成正比；
 *                         ③ 置换吹扫项 —— 保压、仪表吹扫与取样置换的固定消耗。
 *                         三股相加即 BOG 总管流量，是再冷凝器负荷与火炬放散的前置量。
 *                         工艺背景：BOG 少算则再冷凝器负荷不足、罐压上涨被迫放火炬；
 *                         多算则压缩机长期低负荷喘振，故三项必须分列且可追溯。
 * 入参表 (Inputs)       : fTankVol    储罐有效容积 [m3] 典型 20000.0
 *                         fFillPct    装量比 [%] 典型 80.0
 *                         fAmbTemp    环境温度 [degC] 典型 30.0
 *                         fFlashRatio 卸料闪蒸率 [%/h] 典型 0.005
 * 出参表 (Outputs)      : fBogNm3h BOG 总量 [Nm3/h] ｜ fLeakKw 漏热功率 [kW] ｜ bValid
 * 单位 (Units)          : 容积 [m3] ｜ 温度 [degC] ｜ 热功率 [kW] ｜ 气量 [Nm3/h] ｜
 *                         汽化潜热 [kWh/Nm3] ｜ LNG 气化比 [Nm3/m3]
 * 手算算例 (Example)    : fTankVol = 20000.0 m3，fFillPct = 80.0 %，fAmbTemp = 30.0 degC，
 *                         fFlashRatio = 0.005 %/h
 *                         常数：漏热系数 1.5625E-5 [kW/(m3·K)]，LNG 饱和温度 -162.0 degC，
 *                         汽化潜热 0.1200 kWh/Nm3，气化比 600.0 Nm3/m3，置换吹扫 40.0 Nm3/h
 *                         ① 温差 = 30.0 - (-162.0) = 192.0000 K
 *                         ② 漏热功率 = 20000.0 x 192.0 x 1.5625E-5 = 60.0000 kW
 *                         ③ 漏热 BOG = 60.0 / 0.1200 = 500.0000 Nm3/h
 *                         ④ 液体体积 = 20000.0 x 80.0 / 100.0 = 16000.0000 m3
 *                         ⑤ 闪蒸 BOG = 16000.0 x 600.0 x (0.005 / 100.0)
 *                            = 9600000.0 x 0.00005 = 480.0000 Nm3/h
 *                         ⑥ 置换吹扫 = 40.0000 Nm3/h（常量项）
 *                         ⑦ 总 BOG = 500.0 + 480.0 + 40.0 = 1020.0000 Nm3/h，bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 容积与装量越域 / 出口非有限
 *                         任一成立即 bValid = FALSE，fBogNm3h 与 fLeakKw 改写安全值 0.0
 *                         （报零由上层判为「BOG 计量失效」而不按零负荷运行）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 4 个实型入参 ∪ 6 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 两个除数（汽化潜热
 *                         0.1200、100.0）均为字面常量，无动态零分母
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F2 族 14/20
 *============================================================================*)
FUNCTION FC_DL_LngBogRateCalc : BOOL
VAR_INPUT
    fTankVol    : LREAL;   // 储罐有效容积 [m3] / Effective tank volume [m3]
    fFillPct    : LREAL;   // 装量比 [%] / Filling ratio [percent]
    fAmbTemp    : LREAL;   // 环境温度 [degC] / Ambient temperature [degC]
    fFlashRatio : LREAL;   // 卸料闪蒸率 [%/h] / Flash ratio per hour [percent per hour]
END_VAR
VAR_OUTPUT
    fBogNm3h : LREAL;   // BOG 总量 [Nm3/h] / Total boil-off gas flow [Nm3 per hour]
    fLeakKw  : LREAL;   // 漏热功率 [kW] / Heat leak power [kW]
    bValid   : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fDT      : LREAL := 0.0;  // 环境与 LNG 温差 [K] / Ambient to LNG temperature difference
    _fLeakKw  : LREAL := 0.0;  // 漏热功率意图 [kW] / Heat leak power intent [kW]
    _fLeakGas : LREAL := 0.0;  // 漏热 BOG [Nm3/h] / Heat leak BOG flow [Nm3 per hour]
    _fLiqVol  : LREAL := 0.0;  // 液体体积 [m3] / Liquid volume [m3]
    _fFlashGas: LREAL := 0.0;  // 闪蒸 BOG [Nm3/h] / Flash BOG flow [Nm3 per hour]
    _fTotal   : LREAL := 0.0;  // 总 BOG 意图 [Nm3/h] / Total BOG intent [Nm3 per hour]
    _bFin     : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bMid     : BOOL := FALSE; // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut     : BOOL := FALSE; // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_LBR_UA        : LREAL := 1.5625E-5; // 单位容积漏热系数 [kW/(m3·K)] / Volumetric heat leak gain
    DL_LBR_T_LNG     : LREAL := -162.0;    // LNG 饱和温度 [degC] / LNG saturation temperature
    DL_LBR_H_VAP     : LREAL := 0.1200;    // 汽化潜热 [kWh/Nm3] / Latent heat of vaporisation
    DL_LBR_GAS_EQ    : LREAL := 600.0;     // LNG 气化比 [Nm3/m3] / Gas equivalent of LNG
    DL_LBR_PURGE     : LREAL := 40.0;      // 置换与吹扫固定量 [Nm3/h] / Fixed purge flow
    DL_LBR_PCT       : LREAL := 100.0;     // 百分数换算基数 [%] / Percent conversion base
    DL_LBR_VOL_MAX   : LREAL := 300000.0;  // 储罐容积量程上限 [m3] / Tank volume ceiling
    DL_LBR_FILL_MAX  : LREAL := 100.0;     // 装量比上限 [%] / Filling ratio ceiling
    DL_LBR_T_MIN     : LREAL := -60.0;     // 环境温度下限 [degC] / Ambient temperature floor
    DL_LBR_T_MAX     : LREAL := 60.0;      // 环境温度上限 [degC] / Ambient temperature ceiling
    DL_LBR_FLASH_MAX : LREAL := 5.0;       // 闪蒸率上限 [%/h] / Flash ratio ceiling
    DL_LBR_BOG_MAX   : LREAL := 500000.0;  // BOG 量程上限 [Nm3/h] / BOG range ceiling
    DL_LBR_KW_MAX    : LREAL := 20000.0;   // 漏热功率量程上限 [kW] / Heat leak range ceiling
    DL_LBR_ZERO      : LREAL := 0.0;       // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：BOG 流量不得以污染值参与再冷凝器负荷（R19） ---*)
fBogNm3h := 0.0;   // BOG 安全值 [Nm3/h] / Safe BOG flow
fLeakKw  := 0.0;   // 漏热功率安全值 [kW] / Safe heat leak
bValid   := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fTankVol <> fTankVol) OR ((fTankVol - fTankVol) <> (fTankVol - fTankVol)) THEN _bFin := FALSE; END_IF
IF (fFillPct <> fFillPct) OR ((fFillPct - fFillPct) <> (fFillPct - fFillPct)) THEN _bFin := FALSE; END_IF
IF (fAmbTemp <> fAmbTemp) OR ((fAmbTemp - fAmbTemp) <> (fAmbTemp - fAmbTemp)) THEN _bFin := FALSE; END_IF
IF (fFlashRatio <> fFlashRatio) OR ((fFlashRatio - fFlashRatio) <> (fFlashRatio - fFlashRatio)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：容积、装量、环境温度、闪蒸率必须落量程 ---*)
_bDom := TRUE;
IF (fTankVol <= DL_LBR_ZERO) OR (fTankVol > DL_LBR_VOL_MAX) THEN _bDom := FALSE; END_IF
IF (fFillPct < DL_LBR_ZERO) OR (fFillPct > DL_LBR_FILL_MAX) THEN _bDom := FALSE; END_IF
IF (fAmbTemp < DL_LBR_T_MIN) OR (fAmbTemp > DL_LBR_T_MAX) THEN _bDom := FALSE; END_IF
IF (fFlashRatio < DL_LBR_ZERO) OR (fFlashRatio > DL_LBR_FLASH_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：漏热项（温差 -> 热功率 -> 气量） ---*)
_fDT      := fAmbTemp - DL_LBR_T_LNG;
_fLeakKw  := fTankVol * _fDT * DL_LBR_UA;
_fLeakGas := _fLeakKw / DL_LBR_H_VAP;   // 除数常量 0.1200
IF _fLeakGas < DL_LBR_ZERO THEN _fLeakGas := DL_LBR_ZERO; END_IF

(*--- 段 4｜意图计算二：卸料闪蒸项 ---*)
_fLiqVol   := fTankVol * fFillPct / DL_LBR_PCT;   // 除数常量 100.0
_fFlashGas := _fLiqVol * DL_LBR_GAS_EQ * (fFlashRatio / DL_LBR_PCT);
IF _fFlashGas < DL_LBR_ZERO THEN _fFlashGas := DL_LBR_ZERO; END_IF

(*--- 段 5｜意图计算三：三项相加（置换吹扫为常量项） ---*)
_fTotal := _fLeakGas + _fFlashGas + DL_LBR_PURGE;
_fTotal := LIMIT(DL_LBR_ZERO, _fTotal, DL_LBR_BOG_MAX);
_fLeakKw := LIMIT(DL_LBR_ZERO, _fLeakKw, DL_LBR_KW_MAX);

(*--- 段 6｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fDT <> _fDT) OR ((_fDT - _fDT) <> (_fDT - _fDT)) THEN _bMid := FALSE; END_IF
IF (_fLeakKw <> _fLeakKw) OR ((_fLeakKw - _fLeakKw) <> (_fLeakKw - _fLeakKw)) THEN _bMid := FALSE; END_IF
IF (_fLeakGas <> _fLeakGas) OR ((_fLeakGas - _fLeakGas) <> (_fLeakGas - _fLeakGas)) THEN _bMid := FALSE; END_IF
IF (_fLiqVol <> _fLiqVol) OR ((_fLiqVol - _fLiqVol) <> (_fLiqVol - _fLiqVol)) THEN _bMid := FALSE; END_IF
IF (_fFlashGas <> _fFlashGas) OR ((_fFlashGas - _fFlashGas) <> (_fFlashGas - _fFlashGas)) THEN _bMid := FALSE; END_IF
IF (_fTotal <> _fTotal) OR ((_fTotal - _fTotal) <> (_fTotal - _fTotal)) THEN _bMid := FALSE; END_IF

(*--- 段 7｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fTotal <> _fTotal) OR ((_fTotal - _fTotal) <> (_fTotal - _fTotal)) THEN _bOut := FALSE; END_IF
IF (_fLeakKw <> _fLeakKw) OR ((_fLeakKw - _fLeakKw) <> (_fLeakKw - _fLeakKw)) THEN _bOut := FALSE; END_IF

(*--- 段 8｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fBogNm3h := LIMIT(DL_LBR_ZERO, _fTotal, DL_LBR_BOG_MAX);    // BOG 总量限幅下发
    fLeakKw  := LIMIT(DL_LBR_ZERO, _fLeakKw, DL_LBR_KW_MAX);    // 漏热功率限幅下发
    bValid   := TRUE;                                           // 本拍结果可信
    FC_DL_LngBogRateCalc := TRUE;                               // 返回值同步置 TRUE
ELSE
    fBogNm3h := 0.0;    // 故障安全值：报零，上层按计量失效处理 [Nm3/h] / Fail-safe zero
    fLeakKw  := 0.0;    // 故障安全值：报零 [kW] / Fail-safe zero
    bValid   := FALSE;  // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_LngBogRateCalc := FALSE;                              // 返回值同步置 FALSE
END_IF;
END_FUNCTION
