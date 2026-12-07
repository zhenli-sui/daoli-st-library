(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TanPhGradientCalc
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 鞣制 pH 梯度与分段加酸量核算。两出口：
 *                         ① 加酸量 —— 按浴液体积与 pH 落差折算需酸摩尔当量，再乘酸的
 *                            摩尔质量得到质量投加量。酸量算错是最常见的质量事故：算少则
 *                            pH 降不下来、铬吸收不完全（废液铬超标）；算多则 pH 骤降、
 *                            革面酸肿；
 *                         ② pH 落差 —— 起点与目标之差，供分段加酸程序切段判断。
 *                         工艺背景：提碱/酸化必须分段进行，一次加到位会造成局部过酸，
 *                         故本件给出总酸量，由时序件按段数均分执行。
 * 入参表 (Inputs)       : fPhStart  当前 pH [-] 典型 4.0
 *                         fPhTarget 目标 pH [-] 典型 3.4
 *                         fBathVol  浴液体积 [m3] 典型 10.0
 * 出参表 (Outputs)      : fAcidDose 加酸量 [kg] ｜ fPhRamp pH 落差 [-] ｜ bValid 结果可信 [-]
 * 单位 (Units)          : pH [-] ｜ 体积 [m3] ｜ 缓冲当量 [mol/(L·pH)] ｜
 *                         摩尔质量 [g/mol] ｜ 质量 [kg]
 * 手算算例 (Example)    : fPhStart = 4.0，fPhTarget = 3.4，fBathVol = 10.0 m3
 *                         常数：缓冲当量系数 0.0100 mol/(L·pH)，甲酸摩尔质量 46.03 g/mol，
 *                         每立方米 1000.0 L，g 转 kg 系数 1000.0
 *                         ① pH 落差 = 4.0 - 3.4 = 0.6000
 *                         ② 需酸当量 = 10.0 x 1000.0 x 0.0100 x 0.6000 = 60.0000 mol
 *                         ③ 加酸量 = 60.0 x 46.03 / 1000.0 = 2761.8 / 1000.0 = 2.7618 kg
 *                         ④ 分 3 段加酸，每段 pH 落差 = 0.6000 / 3.0 = 0.2000（由时序件执行）
 *                         ⑤ bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / pH 越出 1 ~ 9 / 体积越域 /
 *                         pH 落差为负（目标高于当前，本件不受理提碱）/ 出口非有限，均置
 *                         bValid = FALSE 且两出口改写安全值 0.0（不加酸，避免酸肿）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 3 个实型入参 ∪ 4 个中间量 ∪ 2 个出口量；
 *                         R22 出口只在末尾单点写、主体无 RETURN；R4 全部除数为字面量
 *                         （1000.0 / 1000.0），无动态零分母
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F5 族 43/44
 *============================================================================*)
FUNCTION FC_DL_TanPhGradientCalc : BOOL
VAR_INPUT
    fPhStart  : LREAL;   // 当前 pH [-] / Current pH [-]
    fPhTarget : LREAL;   // 目标 pH [-] / Target pH [-]
    fBathVol  : LREAL;   // 浴液体积 [m3] / Bath volume [m3]
END_VAR
VAR_OUTPUT
    fAcidDose : LREAL;   // 加酸量 [kg] / Acid dose [kg]
    fPhRamp   : LREAL;   // pH 落差 [-] / pH drop [-]
    bValid    : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fRamp   : LREAL := 0.0;   // pH 落差意图 [-] / pH drop intent
    _fVolL   : LREAL := 0.0;   // 浴液体积 [L] / Bath volume in litre [L]
    _fMolEq  : LREAL := 0.0;   // 需酸当量 [mol] / Required acid equivalent [mol]
    _fAcidKg : LREAL := 0.0;   // 加酸量意图 [kg] / Acid dose intent [kg]
    _bFin    : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom    : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bMid    : BOOL := FALSE;  // 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut    : BOOL := FALSE;  // 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_TPG_L_PER_M3 : LREAL := 1000.0; // 立方米转升系数 [L/m3] / Cubic metre to litre
    DL_TPG_G_PER_KG : LREAL := 1000.0; // 克转千克系数 [g/kg] / Gram to kilogram
    DL_TPG_BUF      : LREAL := 0.0100; // 缓冲当量系数 [mol/(L·pH)] / Buffer equivalent gain
    DL_TPG_M_ACID   : LREAL := 46.03;  // 甲酸摩尔质量 [g/mol] / Formic acid molar mass
    DL_TPG_PH_MIN   : LREAL := 1.0;    // pH 量程下限 [-] / pH range floor
    DL_TPG_PH_MAX   : LREAL := 9.0;    // pH 量程上限 [-] / pH range ceiling
    DL_TPG_VOL_MIN  : LREAL := 0.2;    // 浴液体积下限 [m3] / Bath volume floor
    DL_TPG_VOL_MAX  : LREAL := 150.0;  // 浴液体积上限 [m3] / Bath volume ceiling
    DL_TPG_RAMP_MAX : LREAL := 8.0;    // pH 落差量程上限 [-] / pH drop ceiling
    DL_TPG_DOSE_MAX : LREAL := 5000.0; // 加酸量量程上限 [kg] / Acid dose ceiling [kg]
    DL_TPG_ZERO     : LREAL := 0.0;    // 零基准 [-] / Zero base
END_VAR

(*--- 段 0｜出口预置安全值：加酸量不得以污染值下发，默认不加（R19） ---*)
fAcidDose := 0.0;   // 加酸安全值：不加酸，避免酸肿 [kg] / Fail-safe no acid
fPhRamp   := 0.0;   // pH 落差安全值 [-] / Safe pH drop
bValid    := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fPhStart <> fPhStart) OR ((fPhStart - fPhStart) <> (fPhStart - fPhStart)) THEN _bFin := FALSE; END_IF
IF (fPhTarget <> fPhTarget) OR ((fPhTarget - fPhTarget) <> (fPhTarget - fPhTarget)) THEN _bFin := FALSE; END_IF
IF (fBathVol <> fBathVol) OR ((fBathVol - fBathVol) <> (fBathVol - fBathVol)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜意图计算一：pH 落差（正向为降 pH，负向由域闸拦截） ---*)
_fRamp := fPhStart - fPhTarget;

(*--- 段 3｜组态域闸：pH 与体积必须落量程，且必须是降 pH 工艺 ---*)
_bDom := TRUE;
IF (fPhStart < DL_TPG_PH_MIN) OR (fPhStart > DL_TPG_PH_MAX) THEN _bDom := FALSE; END_IF
IF (fPhTarget < DL_TPG_PH_MIN) OR (fPhTarget > DL_TPG_PH_MAX) THEN _bDom := FALSE; END_IF
IF (fBathVol < DL_TPG_VOL_MIN) OR (fBathVol > DL_TPG_VOL_MAX) THEN _bDom := FALSE; END_IF
IF _fRamp < DL_TPG_ZERO THEN _bDom := FALSE; END_IF
IF _fRamp > DL_TPG_RAMP_MAX THEN _bDom := FALSE; END_IF

(*--- 段 4｜意图计算二：需酸当量与加酸量 ---*)
_fVolL   := fBathVol * DL_TPG_L_PER_M3;                 // 乘常量 1000.0
_fMolEq  := _fVolL * DL_TPG_BUF * _fRamp;
_fAcidKg := _fMolEq * DL_TPG_M_ACID / DL_TPG_G_PER_KG;  // 除数常量 1000.0
_fAcidKg := LIMIT(DL_TPG_ZERO, _fAcidKg, DL_TPG_DOSE_MAX);

(*--- 段 5｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fRamp <> _fRamp) OR ((_fRamp - _fRamp) <> (_fRamp - _fRamp)) THEN _bMid := FALSE; END_IF
IF (_fVolL <> _fVolL) OR ((_fVolL - _fVolL) <> (_fVolL - _fVolL)) THEN _bMid := FALSE; END_IF
IF (_fMolEq <> _fMolEq) OR ((_fMolEq - _fMolEq) <> (_fMolEq - _fMolEq)) THEN _bMid := FALSE; END_IF
IF (_fAcidKg <> _fAcidKg) OR ((_fAcidKg - _fAcidKg) <> (_fAcidKg - _fAcidKg)) THEN _bMid := FALSE; END_IF

(*--- 段 6｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fAcidKg <> _fAcidKg) OR ((_fAcidKg - _fAcidKg) <> (_fAcidKg - _fAcidKg)) THEN _bOut := FALSE; END_IF
IF (_fRamp <> _fRamp) OR ((_fRamp - _fRamp) <> (_fRamp - _fRamp)) THEN _bOut := FALSE; END_IF

(*--- 段 7｜出口统一裁决：三集合并集，唯一出口赋值段（R19/R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fAcidDose := LIMIT(DL_TPG_ZERO, _fAcidKg, DL_TPG_DOSE_MAX);   // 加酸量限幅下发
    fPhRamp   := LIMIT(DL_TPG_ZERO, _fRamp, DL_TPG_RAMP_MAX);     // pH 落差限幅下发
    bValid    := TRUE;                                            // 本拍结果可信
    FC_DL_TanPhGradientCalc := TRUE;                              // 返回值同步置 TRUE
ELSE
    fAcidDose := 0.0;   // 故障安全值：不加酸 [kg] / Fail-safe no acid
    fPhRamp   := 0.0;   // 故障安全值：落差报零 [-] / Fail-safe zero
    bValid    := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_TanPhGradientCalc := FALSE;                             // 返回值同步置 FALSE
END_IF;
END_FUNCTION
