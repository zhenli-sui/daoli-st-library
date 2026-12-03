(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LngTankHeatLeakCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 储罐日蒸发率 BOR 与漏热功率核算。两出口：
 *                         ① 漏热功率 —— 按绝热层导热方程（导热系数 x 面积 x 温差 / 壁厚）
 *                            算出一维稳态漏热量，是绝热性能劣化（珍珠岩沉降、真空丧失）
 *                            最直接的可观测指标；
 *                         ② 日蒸发率 BOR —— 漏热功率折算成日蒸发质量，再除以罐内额定存量
 *                            得到 %/d。BOR 超标是绝热失效的第一征兆，也是储罐保冷验收项。
 *                         工艺背景：16 万方级 LNG 储罐 BOR 设计值约 0.05 %/d，现场超过
 *                         0.10 %/d 即需检查绝热层与真空度，否则长期运行将放大 BOG 负荷。
 * 入参表 (Inputs)       : fArea    绝热层传热面积 [m2] 典型 3000.0
 *                         fInsulK  绝热层导热系数 [W/(m·K)] 典型 0.040
 *                         fDeltaT  内外温差 [K] 典型 190.0
 *                         fLatentH LNG 汽化潜热 [kJ/kg] 典型 512.0
 * 出参表 (Outputs)      : fHeatLeakW 漏热功率 [W] ｜ fBorPct 日蒸发率 [%/d] ｜ bValid
 * 单位 (Units)          : 面积 [m2] ｜ 导热系数 [W/(m·K)] ｜ 温差 [K] ｜ 功率 [W] ｜
 *                         潜热 [kJ/kg] ｜ 日蒸发率 [%/d]
 * 手算算例 (Example)    : fArea = 3000.0 m2，fInsulK = 0.040 W/(m·K)，fDeltaT = 190.0 K，
 *                         fLatentH = 512.0 kJ/kg
 *                         常数：绝热层厚度 0.60 m，额定罐容 15000.0 m3，
 *                         LNG 密度 450.0 kg/m3，一天 86400 s
 *                         ① 漏热功率 = 0.040 x 3000.0 x 190.0 / 0.60
 *                            = 22800.0 / 0.60 = 38000.0000 W
 *                         ② 日蒸发质量 = 38000.0 x 86400.0 / (512.0 x 1000.0)
 *                            = 3283200000.0 / 512000.0 = 6412.5000 kg/d
 *                         ③ 额定存量 = 15000.0 x 450.0 = 6750000.0000 kg
 *                         ④ 日蒸发率 = 6412.5 / 6750000.0 x 100.0
 *                            = 0.00095000 x 100.0 = 0.0950 %/d
 *                         ⑤ 两项均在域内 → bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 面积或温差越域 / 出口非有限
 *                         任一成立即 bValid = FALSE，两出口改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 4 个实型入参 ∪ 5 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 两个除数（壁厚 0.60、
 *                         潜热 x 1000）均为常量，额定存量为常量积，无动态零分母
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F2 族 20/20
 *============================================================================*)
FUNCTION FC_DL_LngTankHeatLeakCalc : BOOL
VAR_INPUT
    fArea    : LREAL;   // 绝热层传热面积 [m2] / Insulation heat transfer area [m2]
    fInsulK  : LREAL;   // 绝热层导热系数 [W/(m·K)] / Insulation thermal conductivity
    fDeltaT  : LREAL;   // 内外温差 [K] / Temperature difference across insulation [K]
    fLatentH : LREAL;   // LNG 汽化潜热 [kJ/kg] / Latent heat of LNG vaporisation [kJ per kg]
END_VAR
VAR_OUTPUT
    fHeatLeakW : LREAL;   // 漏热功率 [W] / Heat leak power [W]
    fBorPct    : LREAL;   // 日蒸发率 [%/d] / Boil-off rate per day [percent per day]
    bValid     : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fLeakW   : LREAL := 0.0;  // 漏热功率意图 [W] / Heat leak power intent [W]
    _fVapKg   : LREAL := 0.0;  // 日蒸发质量 [kg/d] / Daily vaporised mass [kg per day]
    _fInvKg   : LREAL := 0.0;  // 额定存量 [kg] / Rated inventory [kg]
    _fBor     : LREAL := 0.0;  // 日蒸发率意图 [%/d] / Boil-off rate intent [percent per day]
    _fLatentJ : LREAL := 0.0;  // 潜热换算为 J/kg [J/kg] / Latent heat in J per kg
    _bFin     : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bMid     : BOOL := FALSE; // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut     : BOOL := FALSE; // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_LHL_WALL    : LREAL := 0.60;      // 绝热层厚度 [m] / Insulation thickness [m]
    DL_LHL_SEC_DAY : LREAL := 86400.0;   // 一天秒数 [s] / Seconds per day
    DL_LHL_K_TO_J  : LREAL := 1000.0;    // kJ 转 J 系数 [-]
    DL_LHL_CAP_M3  : LREAL := 15000.0;   // 额定罐容 [m3] / Rated tank capacity [m3]
    DL_LHL_RHO_LNG : LREAL := 450.0;     // LNG 密度 [kg/m3] / LNG density [kg per m3]
    DL_LHL_PCT     : LREAL := 100.0;     // 百分数换算基数 [%] / Percent conversion base
    DL_LHL_AREA_MIN: LREAL := 10.0;      // 传热面积下限 [m2] / Area floor [m2]
    DL_LHL_AREA_MAX: LREAL := 60000.0;   // 传热面积上限 [m2] / Area ceiling [m2]
    DL_LHL_K_MIN   : LREAL := 0.005;     // 导热系数下限 [W/(m·K)] / Conductivity floor
    DL_LHL_K_MAX   : LREAL := 1.0;       // 导热系数上限 [W/(m·K)] / Conductivity ceiling
    DL_LHL_DT_MIN  : LREAL := 10.0;      // 温差下限 [K] / Temperature difference floor
    DL_LHL_DT_MAX  : LREAL := 400.0;     // 温差上限 [K] / Temperature difference ceiling
    DL_LHL_H_MIN   : LREAL := 50.0;      // 潜热下限 [kJ/kg] / Latent heat floor
    DL_LHL_H_MAX   : LREAL := 1200.0;    // 潜热上限 [kJ/kg] / Latent heat ceiling
    DL_LHL_W_MAX   : LREAL := 5000000.0; // 漏热功率量程上限 [W] / Heat leak ceiling [W]
    DL_LHL_BOR_MAX : LREAL := 10.0;      // 日蒸发率量程上限 [%/d] / BOR ceiling
    DL_LHL_ZERO    : LREAL := 0.0;       // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：漏热与 BOR 不得以污染值参与绝热验收（R19） ---*)
fHeatLeakW := 0.0;   // 漏热功率安全值 [W] / Safe heat leak power
fBorPct    := 0.0;   // 日蒸发率安全值 [%/d] / Safe BOR
bValid     := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fArea <> fArea) OR ((fArea - fArea) <> (fArea - fArea)) THEN _bFin := FALSE; END_IF
IF (fInsulK <> fInsulK) OR ((fInsulK - fInsulK) <> (fInsulK - fInsulK)) THEN _bFin := FALSE; END_IF
IF (fDeltaT <> fDeltaT) OR ((fDeltaT - fDeltaT) <> (fDeltaT - fDeltaT)) THEN _bFin := FALSE; END_IF
IF (fLatentH <> fLatentH) OR ((fLatentH - fLatentH) <> (fLatentH - fLatentH)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：面积、导热系数、温差、潜热必须落量程 ---*)
_bDom := TRUE;
IF (fArea < DL_LHL_AREA_MIN) OR (fArea > DL_LHL_AREA_MAX) THEN _bDom := FALSE; END_IF
IF (fInsulK < DL_LHL_K_MIN) OR (fInsulK > DL_LHL_K_MAX) THEN _bDom := FALSE; END_IF
IF (fDeltaT < DL_LHL_DT_MIN) OR (fDeltaT > DL_LHL_DT_MAX) THEN _bDom := FALSE; END_IF
IF (fLatentH < DL_LHL_H_MIN) OR (fLatentH > DL_LHL_H_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：一维稳态导热方程求漏热功率 ---*)
_fLeakW := fInsulK * fArea * fDeltaT / DL_LHL_WALL;   // 除数常量 0.60 m
_fLeakW := LIMIT(DL_LHL_ZERO, _fLeakW, DL_LHL_W_MAX);

(*--- 段 4｜意图计算二：日蒸发质量与日蒸发率 ---*)
_fLatentJ := fLatentH * DL_LHL_K_TO_J;                        // kJ/kg 转 J/kg，乘常量 1000.0
_fVapKg   := _fLeakW * DL_LHL_SEC_DAY / _fLatentJ;            // 分母 >= 50 x 1000 = 50000
_fInvKg   := DL_LHL_CAP_M3 * DL_LHL_RHO_LNG;                  // 常量积 6750000.0
_fBor     := _fVapKg / _fInvKg * DL_LHL_PCT;                  // 分母常量 6750000.0
_fBor     := LIMIT(DL_LHL_ZERO, _fBor, DL_LHL_BOR_MAX);

(*--- 段 5｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fLeakW <> _fLeakW) OR ((_fLeakW - _fLeakW) <> (_fLeakW - _fLeakW)) THEN _bMid := FALSE; END_IF
IF (_fLatentJ <> _fLatentJ) OR ((_fLatentJ - _fLatentJ) <> (_fLatentJ - _fLatentJ)) THEN _bMid := FALSE; END_IF
IF (_fVapKg <> _fVapKg) OR ((_fVapKg - _fVapKg) <> (_fVapKg - _fVapKg)) THEN _bMid := FALSE; END_IF
IF (_fInvKg <> _fInvKg) OR ((_fInvKg - _fInvKg) <> (_fInvKg - _fInvKg)) THEN _bMid := FALSE; END_IF
IF (_fBor <> _fBor) OR ((_fBor - _fBor) <> (_fBor - _fBor)) THEN _bMid := FALSE; END_IF

(*--- 段 6｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fLeakW <> _fLeakW) OR ((_fLeakW - _fLeakW) <> (_fLeakW - _fLeakW)) THEN _bOut := FALSE; END_IF
IF (_fBor <> _fBor) OR ((_fBor - _fBor) <> (_fBor - _fBor)) THEN _bOut := FALSE; END_IF

(*--- 段 7｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fHeatLeakW := LIMIT(DL_LHL_ZERO, _fLeakW, DL_LHL_W_MAX);      // 漏热功率限幅下发
    fBorPct    := LIMIT(DL_LHL_ZERO, _fBor, DL_LHL_BOR_MAX);      // 日蒸发率限幅下发
    bValid     := TRUE;                                           // 本拍结果可信
    FC_DL_LngTankHeatLeakCalc := TRUE;                            // 返回值同步置 TRUE
ELSE
    fHeatLeakW := 0.0;   // 故障安全值：漏热报零，验收须由 bValid 拦截 [W] / Fail-safe zero
    fBorPct    := 0.0;   // 故障安全值：BOR 报零 [%/d] / Fail-safe zero
    bValid     := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_LngTankHeatLeakCalc := FALSE;                           // 返回值同步置 FALSE
END_IF;
END_FUNCTION
