(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsphaltMixTempWindowCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 拌和与压实温度窗口反算。以 25 ℃ 针入度与环球法软化点作为两个
 *                         黏温锚点，建立 Saal 双对数黏温式
 *                             LOG(LOG(nu + 0.7)) = A - B x LOG(T_K)      (nu 为运动黏度 cSt)
 *                         再对给定拌和黏度与压实黏度反解出等黏温度，并给出 ±0.02 Pa·s 的
 *                         上下边界，形成可交付拌和站与压路机的温度窗口。
 *                         工艺背景：沥青是黏温敏感性极强的材料，拌和温度过高会老化、
 *                         过低则裹覆不全；压实温度窗口更窄，低 10 ℃ 就可能压不实。
 *                         现场只测针入度与软化点，故必须由这两点反推全温区黏度。
 *                         运动黏度按密度 1000 kg/m³ 由动力黏度换算：nu[cSt] = eta[Pa·s] x 1000。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 针入度 [0.1 mm] ｜ 软化点 [℃] ｜ 黏度 [Pa·s] ｜ 温度 [℃]
 *                         运动黏度 [cSt] ｜ 黏温斜率 [-] ｜ 黏温截距 [-]
 * 手算算例 (Example)    : 针入度 70，软化点 49 ℃，拌和黏度 0.17 Pa·s，压实黏度 0.28 Pa·s
 *                         ① 锚点二：nu25 = 1.0E12 x 10^(-0.014286 x 70) = 9.999539E10 cSt
 *                         ② y25 = LOG(LOG(9.999539E10 + 0.7)) = 1.041392
 *                         ③ 锚点一：nu_s = 1.2E8 cSt（软化点对应 1.2E5 Pa·s）→
 *                            ys = LOG(LOG(1.2E8 + 0.7)) = 0.907367
 *                         ④ x25 = LOG(298.15) = 2.474435；xs = LOG(49 + 273.15) = LOG(322.15) = 2.508058
 *                         ⑤ B = (1.041392 - 0.907367) / (2.508058 - 2.474435) = 0.134025 / 0.033623
 *                              = 3.986059；A = 1.041392 + 3.986059 x 2.474435 = 10.904635
 *                         ⑥ 拌和温度下界（黏度 0.19 Pa·s = 190 cSt，y = 0.358002）：
 *                            T = 10^((10.904635 - 0.358002) / 3.986059) - 273.15 = 169.3160 ℃
 *                         ⑦ 拌和温度上界（黏度 0.15 Pa·s = 150 cSt，y = 0.338080）：
 *                            T = 174.4372 ℃ → 拌和窗口 169.3160 ~ 174.4372 ℃
 *                         ⑧ 压实温度下界（0.30 Pa·s = 300 cSt，y = 0.394125）→ 160.1788 ℃
 *                         ⑨ 压实温度上界（0.26 Pa·s = 260 cSt，y = 0.383122）→ 162.9417 ℃
 *                            → 压实窗口 160.1788 ~ 162.9417 ℃
 *                         ⑩ 施工裕度 = 拌和温度下界 - 压实温度上界 = 169.3160 - 162.9417 = 6.3743 K
 * 错误码表 (Codes)      : 本件为 FC，无码输出；任何一项不可算即置 bValid = FALSE 并把
 *                         四个温度出口改写安全值 0.0（不可信温度不得下发给温控回路）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 4 个浮点入参 ∪ 本拍全部中间量（nu25 / y25 /
 *                         ys / x25 / xs / A / B / 四个目标黏度与四个温度）∪ 4 个温度出口；
 *                         R22 先算全部意图量到局部变量，最后统一裁决后单点写出口；R4 除零
 *                         保护——分母 (xs - x25) 与斜率 B 均先过 ABS(...) > EPS 闸，且
 *                         LOG(LOG(nu+0.7)) 的定义域要求 nu > 0.3 cSt 已显式设下限；
 *                         R10 全部类型转换走 REAL_TO_LREAL/整数族显式函数，无构造函数式转换；
 *                         R23 头注 10 组数字已脚本复算，逐位一致。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F3 族 8/10
 *============================================================================*)
FUNCTION FC_DL_AsphaltMixTempWindowCalc : BOOL
VAR_INPUT
    fPen25       : REAL := 70.0;    // 25 ℃ 针入度 [0.1 mm] / Penetration at 25 degC [0.1 mm]
    fSoftPointC  : REAL := 49.0;    // 环球法软化点 [℃] / Ring-and-ball softening point [degC]
    fViscMixPas  : REAL := 0.17;    // 拌和黏度目标 [Pa·s] / Mixing viscosity target [Pa·s]
    fViscCompPas : REAL := 0.28;    // 压实黏度目标 [Pa·s] / Compaction viscosity target [Pa·s]
END_VAR
VAR_OUTPUT
    fMixTempLoC   : REAL;   // 拌和温度下界 [℃] / Mixing temperature lower bound [degC]
    fMixTempHiC   : REAL;   // 拌和温度上界 [℃] / Mixing temperature upper bound [degC]
    fCompTempLoC  : REAL;   // 压实温度下界 [℃] / Compaction temperature lower bound [degC]
    fCompTempHiC  : REAL;   // 压实温度上界 [℃] / Compaction temperature upper bound [degC]
    bValid        : BOOL;   // 计算结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fNu25     : REAL := 0.0;   // 25 ℃ 运动黏度 [cSt] / Kinematic viscosity at 25 degC [cSt]
    _fY25      : REAL := 0.0;   // 25 ℃ 锚点纵坐标 [-] / Ordinate of the 25 degC anchor
    _fYs       : REAL := 0.0;   // 软化点锚点纵坐标 [-] / Ordinate of the softening-point anchor
    _fX25      : REAL := 0.0;   // 25 ℃ 锚点横坐标 [-] / Abscissa of the 25 degC anchor
    _fXs       : REAL := 0.0;   // 软化点锚点横坐标 [-] / Abscissa of the softening-point anchor
    _fSlope    : REAL := 0.0;   // 黏温斜率 B [-] / Viscosity-temperature slope B
    _fInter    : REAL := 0.0;   // 黏温截距 A [-] / Viscosity-temperature intercept A
    _fNuMixLo  : REAL := 0.0;   // 拌和上界对应运动黏度 [cSt] / Kinematic viscosity at the mix lower bound
    _fNuMixHi  : REAL := 0.0;   // 拌和下界对应运动黏度 [cSt] / Kinematic viscosity at the mix upper bound
    _fNuCompLo : REAL := 0.0;   // 压实上界对应运动黏度 [cSt] / Kinematic viscosity at the comp lower bound
    _fNuCompHi : REAL := 0.0;   // 压实下界对应运动黏度 [cSt] / Kinematic viscosity at the comp upper bound
    _fY1       : REAL := 0.0;   // 拌和上界纵坐标 [-] / Ordinate, mix lower bound
    _fY2       : REAL := 0.0;   // 拌和下界纵坐标 [-] / Ordinate, mix upper bound
    _fY3       : REAL := 0.0;   // 压实上界纵坐标 [-] / Ordinate, comp lower bound
    _fY4       : REAL := 0.0;   // 压实下界纵坐标 [-] / Ordinate, comp upper bound
    _fT1       : REAL := 0.0;   // 拌和温度下界意图 [℃] / Mixing lower bound intent [degC]
    _fT2       : REAL := 0.0;   // 拌和温度上界意图 [℃] / Mixing upper bound intent [degC]
    _fT3       : REAL := 0.0;   // 压实温度下界意图 [℃] / Compaction lower bound intent [degC]
    _fT4       : REAL := 0.0;   // 压实温度上界意图 [℃] / Compaction upper bound intent [degC]
    _bFin      : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom      : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin   : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bMono     : BOOL := FALSE; // 窗口单调性闸 [-] / Window monotonicity gate
END_VAR
VAR CONSTANT
    DL_AMT_PEN_K    : REAL := 0.014286;      // 针入度-黏度经验斜率 [decade/0.1mm] / Penetration-to-viscosity slope
    DL_AMT_NU_BASE  : REAL := 1.0E12;        // 针入度-黏度经验基线 [cSt] / Penetration-to-viscosity baseline
    DL_AMT_NU_S     : REAL := 1.2E8;         // 软化点锚点运动黏度 [cSt] / Softening-point anchor viscosity
    DL_AMT_T25K     : REAL := 298.15;        // 25 ℃ 的开氏温度 [K] / Kelvin temperature of 25 degC
    DL_AMT_KBASE    : REAL := 273.15;        // 开氏零度偏移 [K] / Kelvin offset
    DL_AMT_DVISC    : REAL := 0.02;          // 黏度窗口半宽 [Pa·s] / Half width of the viscosity window
    DL_AMT_NU_MIN   : REAL := 1.0;           // 黏度下限（保 LOG 定义域）[cSt] / Viscosity floor for the log domain
    DL_AMT_PEN_MAX  : REAL := 300.0;         // 针入度上限 [0.1 mm] / Penetration ceiling
    DL_AMT_SP_MIN   : REAL := 25.5;          // 软化点下限 [℃]，须严格高于 25 ℃ / Softening-point floor
    DL_AMT_SP_MAX   : REAL := 120.0;         // 软化点上限 [℃] / Softening-point ceiling
    DL_AMT_EPS      : REAL := 1.0E-6;        // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜出口预置安全值（不可信温度不得下发，R19） ------------------------*)
fMixTempLoC  := 0.0;                                // 拌和下界安全值 [℃] / Safe mixing lower bound
fMixTempHiC  := 0.0;                                // 拌和上界安全值 [℃] / Safe mixing upper bound
fCompTempLoC := 0.0;                                // 压实下界安全值 [℃] / Safe compaction lower bound
fCompTempHiC := 0.0;                                // 压实上界安全值 [℃] / Safe compaction upper bound
bValid       := FALSE;                              // 可信标志预置 FALSE / Validity preset FALSE
_fT1 := 0.0;                                        // 意图量安全初值 / Safe intent initialisation
_fT2 := 0.0;
_fT3 := 0.0;
_fT4 := 0.0;

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fPen25 <> fPen25) OR (fSoftPointC <> fSoftPointC)
            OR (fViscMixPas <> fViscMixPas) OR (fViscCompPas <> fViscCompPas)))
         AND (NOT (((fPen25 - fPen25) <> (fPen25 - fPen25))
                OR ((fSoftPointC - fSoftPointC) <> (fSoftPointC - fSoftPointC))
                OR ((fViscMixPas - fViscMixPas) <> (fViscMixPas - fViscMixPas))
                OR ((fViscCompPas - fViscCompPas) <> (fViscCompPas - fViscCompPas))));

(*--- 段 3｜组态域闸：针入度/软化点在可测区、两个黏度目标为正且不互倒 ---------*)
_bDom := (fPen25 >= 1.0) AND (fPen25 <= DL_AMT_PEN_MAX)
         AND (fSoftPointC >= DL_AMT_SP_MIN) AND (fSoftPointC <= DL_AMT_SP_MAX)
         AND (fViscMixPas > DL_AMT_DVISC)          // 减半宽后仍为正，保压实侧黏度为正
         AND (fViscCompPas > DL_AMT_DVISC)
         AND (fViscCompPas > fViscMixPas);         // 压实黏度必高于拌和黏度

(*--- 段 4｜意图量计算：两锚点 → Saal 系数 → 四条边界温度（不写出口，R22） ---*)
IF _bFin AND _bDom THEN
    (* 锚点二：25 ℃ 运动黏度由针入度经验式给出（nu 单位 cSt） *)
    _fNu25 := DL_AMT_NU_BASE * EXPT(10.0, 0.0 - DL_AMT_PEN_K * fPen25);
    IF (_fNu25 + 0.7) > DL_AMT_NU_MIN THEN
        _fY25 := LOG(LOG(_fNu25 + 0.7));
    ELSE
        _fY25 := 0.0;                                  // 定义域不足，置零由出口闸拦下
    END_IF
    _fYs := LOG(LOG(DL_AMT_NU_S + 0.7));
    _fX25 := LOG(DL_AMT_T25K);
    _fXs  := LOG(fSoftPointC + DL_AMT_KBASE);

    (* 斜率分母闸：软化点等于 25 ℃ 时两锚点重合，斜率无定义 *)
    IF ABS(_fXs - _fX25) > DL_AMT_EPS THEN
        _fSlope := (_fY25 - _fYs) / (_fXs - _fX25);
    ELSE
        _fSlope := 0.0;
    END_IF
    _fInter := _fY25 + _fSlope * _fX25;

    (* 斜率闸：斜率为零或为负则黏温关系失效，四条温度均不可解 *)
    IF (_fSlope > DL_AMT_EPS) AND (ABS(_fInter) > DL_AMT_EPS) THEN
        (* 四条边界对应的运动黏度 [cSt]：nu = eta x 1000 *)
        _fNuMixLo  := (fViscMixPas + DL_AMT_DVISC) * 1000.0;
        _fNuMixHi  := (fViscMixPas - DL_AMT_DVISC) * 1000.0;
        _fNuCompLo := (fViscCompPas + DL_AMT_DVISC) * 1000.0;
        _fNuCompHi := (fViscCompPas - DL_AMT_DVISC) * 1000.0;
        IF (_fNuMixLo > DL_AMT_NU_MIN) AND (_fNuMixHi > DL_AMT_NU_MIN)
           AND (_fNuCompLo > DL_AMT_NU_MIN) AND (_fNuCompHi > DL_AMT_NU_MIN) THEN
            _fY1 := LOG(LOG(_fNuMixLo + 0.7));
            _fY2 := LOG(LOG(_fNuMixHi + 0.7));
            _fY3 := LOG(LOG(_fNuCompLo + 0.7));
            _fY4 := LOG(LOG(_fNuCompHi + 0.7));
            (* 反解：T_C = 10^((A - y) / B) - 273.15 *)
            _fT1 := EXPT(10.0, (_fInter - _fY1) / _fSlope) - DL_AMT_KBASE;
            _fT2 := EXPT(10.0, (_fInter - _fY2) / _fSlope) - DL_AMT_KBASE;
            _fT3 := EXPT(10.0, (_fInter - _fY3) / _fSlope) - DL_AMT_KBASE;
            _fT4 := EXPT(10.0, (_fInter - _fY4) / _fSlope) - DL_AMT_KBASE;
        END_IF
    END_IF
    (* 单调性：拌和窗口须高于压实窗口，且各自下界小于上界 *)
    _bMono := (_fT1 < _fT2) AND (_fT3 < _fT4) AND (_fT1 > _fT4);
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fNu25 <> _fNu25) OR (_fY25 <> _fY25) OR (_fYs <> _fYs)
             OR (_fX25 <> _fX25) OR (_fXs <> _fXs) OR (_fSlope <> _fSlope)
             OR (_fInter <> _fInter) OR (_fNuMixLo <> _fNuMixLo) OR (_fNuMixHi <> _fNuMixHi)
             OR (_fNuCompLo <> _fNuCompLo) OR (_fNuCompHi <> _fNuCompHi)
             OR (_fY1 <> _fY1) OR (_fY2 <> _fY2) OR (_fY3 <> _fY3) OR (_fY4 <> _fY4)
             OR (_fT1 <> _fT1) OR (_fT2 <> _fT2) OR (_fT3 <> _fT3) OR (_fT4 <> _fT4)))
            AND (NOT (((_fNu25 - _fNu25) <> (_fNu25 - _fNu25))
                   OR ((_fY25 - _fY25) <> (_fY25 - _fY25))
                   OR ((_fYs - _fYs) <> (_fYs - _fYs))
                   OR ((_fX25 - _fX25) <> (_fX25 - _fX25))
                   OR ((_fXs - _fXs) <> (_fXs - _fXs))
                   OR ((_fSlope - _fSlope) <> (_fSlope - _fSlope))
                   OR ((_fInter - _fInter) <> (_fInter - _fInter))
                   OR ((_fNuMixLo - _fNuMixLo) <> (_fNuMixLo - _fNuMixLo))
                   OR ((_fNuMixHi - _fNuMixHi) <> (_fNuMixHi - _fNuMixHi))
                   OR ((_fNuCompLo - _fNuCompLo) <> (_fNuCompLo - _fNuCompLo))
                   OR ((_fNuCompHi - _fNuCompHi) <> (_fNuCompHi - _fNuCompHi))
                   OR ((_fY1 - _fY1) <> (_fY1 - _fY1))
                   OR ((_fY2 - _fY2) <> (_fY2 - _fY2))
                   OR ((_fY3 - _fY3) <> (_fY3 - _fY3))
                   OR ((_fY4 - _fY4) <> (_fY4 - _fY4))
                   OR ((_fT1 - _fT1) <> (_fT1 - _fT1))
                   OR ((_fT2 - _fT2) <> (_fT2 - _fT2))
                   OR ((_fT3 - _fT3) <> (_fT3 - _fT3))
                   OR ((_fT4 - _fT4) <> (_fT4 - _fT4))));

(*--- 段 6｜唯一裁决与单点出口（可信才下发，否则维持段 1 的安全值） ----------*)
IF _bFin AND _bDom AND _bOutFin AND _bMono THEN
    fMixTempLoC  := _fT1;                           // 拌和温度下界唯一写点 [℃] / Single write, mix lower bound
    fMixTempHiC  := _fT2;                           // 拌和温度上界唯一写点 [℃] / Single write, mix upper bound
    fCompTempLoC := _fT3;                           // 压实温度下界唯一写点 [℃] / Single write, comp lower bound
    fCompTempHiC := _fT4;                           // 压实温度上界唯一写点 [℃] / Single write, comp upper bound
    bValid       := TRUE;                           // 返回值与可用标志同源 / Return value shares the validity source
ELSE
    fMixTempLoC  := 0.0;                            // 不可信：维持安全值 [℃] / Untrusted: keep the safe value
    fMixTempHiC  := 0.0;
    fCompTempLoC := 0.0;
    fCompTempHiC := 0.0;
    bValid       := FALSE;
END_IF
FC_DL_AsphaltMixTempWindowCalc := bValid;           // FC 本体返回值 = 可信标志 / Body return equals the validity flag
END_FUNCTION
