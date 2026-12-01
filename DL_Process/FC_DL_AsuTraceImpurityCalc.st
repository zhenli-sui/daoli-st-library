(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsuTraceImpurityCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 分子筛纯化器出口微量杂质的裕度核算，含露点与含水量的双向折算。
 *                         ① 正向：露点 ℃ → 饱和水汽分压（Magnus 式）→ 体积分数 ppm；
 *                         ② 反向：ppm → 分压 → 露点 ℃，用于自检折算链是否闭合；
 *                         ③ 输出露点裕度（K）、CO2 裕度（%）、碳氢残留指数（0 = 无，1 = 到限）。
 *                         工艺背景：分子筛出口露点一旦抬高 5 K，深冷主换热器就会逐步结冰
 *                         堵死，停车解冻要 3 天。所以现场既看露点值，也看 ppm 与 CO2、碳氢的
 *                         组合裕度——三个指标任一到限都必须提前切换再生。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 露点 [℃] ｜ CO2 [ppm] ｜ 碳氢 [ppm] ｜ 水汽分压 [Pa]
 *                         含水量 [ppm(vol)] ｜ 裕度 [K] / [%] ｜ 指数 [-]
 * 手算算例 (Example)    : 实测露点 -68 ℃，露点设定 -60 ℃，CO2 实测 0.75 ppm，CO2 设定 1.0 ppm，
 *                         碳氢 0.125 ppm，碳氢许可 0.5 ppm
 *                         ① 分压 Pws(-68) = 610.94 x 10^(7.5 x (-68) / (237.3 + (-68)))
 *                            = 610.94 x 10^(-3.012405) = 0.593738 Pa
 *                         ② 含水量 = 0.593738 / 101325 x 1E6 = 5.859734 ppm(vol)
 *                         ③ 反向折算自检：L = LOG(0.593738 / 610.94) = -3.012405；
 *                            T = 237.3 x (-3.012405) / (7.5 + 3.012405) = -68.000000 ℃
 *                            与实测 -68 ℃ 之差 0.000000 K < 0.01 K → 折算链闭合
 *                         ④ 露点裕度 = -60 - (-68) = 8.000000 K
 *                         ⑤ CO2 裕度 = (1.0 - 0.75) / 1.0 x 100 = 25.000000 %
 *                         ⑥ 碳氢残留指数 = 0.125 / 0.5 = 0.250000
 *                         ⑦ 三项均在限内 → bValid = TRUE
 * 错误码表 (Codes)      : 本件为 FC，无码输出；任何一项不可算或折算链不闭合即置
 *                         bValid = FALSE，并把三个模拟出口改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 5 个浮点入参 ∪ 9 个本拍中间量 ∪ 3 个出口量，
 *                         不可信时三个出口全部改写 0.0；R22 意图量先全部算完再统一裁决，
 *                         出口只在末尾单点写；R4 除零保护——CO2 设定、碳氢许可两个分母
 *                         均先过 ABS(...) > EPS 闸，Magnus 式分母 (237.3 + T) 在域闸内
 *                         恒为正；R23 头注 7 组数字已脚本复算，表达式可逐位重算。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F4 族 2/10
 *============================================================================*)
FUNCTION FC_DL_AsuTraceImpurityCalc : BOOL
VAR_INPUT
    fDewPointC   : REAL := -68.0;     // 实测露点 [℃] / Measured dew point [degC]
    fDewPointSpC : REAL := -60.0;     // 露点设定 [℃] / Dew point setpoint [degC]
    fCo2Ppm      : REAL := 0.75;      // CO2 实测 [ppm] / Measured CO2 [ppm]
    fCo2SpPpm    : REAL := 1.0;       // CO2 许可 [ppm] / CO2 allowance [ppm]
    fHcPpm       : REAL := 0.125;     // 碳氢实测 [ppm] / Measured hydrocarbon [ppm]
END_VAR
VAR_OUTPUT
    fDewMarginC  : REAL;   // 露点裕度 [K] / Dew point margin [K]
    fCo2MarginPct: REAL;   // CO2 裕度 [%] / CO2 margin [percent]
    fHcIndex     : REAL;   // 碳氢残留指数 [-] / Hydrocarbon residual index
    bValid       : BOOL;   // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fPwsTmp    : REAL := 0.0;    // 饱和水汽分压意图 [Pa] / Saturation vapour pressure intent [Pa]
    _fPpmTmp    : REAL := 0.0;    // 含水量意图 [ppm] / Water content intent [ppm]
    _fLgTmp     : REAL := 0.0;    // 分压比对数 [-] / Log of the pressure ratio
    _fTdpChk    : REAL := 0.0;    // 反向折算露点 [℃] / Back-calculated dew point [degC]
    _fMarginTmp : REAL := 0.0;    // 露点裕度意图 [K] / Dew margin intent [K]
    _fCo2Tmp    : REAL := 0.0;    // CO2 裕度意图 [%] / CO2 margin intent [percent]
    _fHcTmp     : REAL := 0.0;    // 碳氢指数意图 [-] / Hydrocarbon index intent
    _fDenTmp    : REAL := 0.0;    // Magnus 式分母 [℃] / Magnus denominator [degC]
    _fPpmSp     : REAL := 0.0;    // 设定露点对应的含水量 [ppm] / Water content at the setpoint [ppm]
    _bFin       : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE;  // 出口集有限性闸 [-] / Outlet finiteness gate
    _bChain     : BOOL := FALSE;  // 折算链闭合闸 [-] / Conversion chain closure gate
END_VAR
VAR CONSTANT
    DL_ATI_P0     : REAL := 101325.0;   // 标准大气压 [Pa] / Standard atmospheric pressure [Pa]
    DL_ATI_EA     : REAL := 610.94;     // Magnus 式系数 A [Pa] / Magnus coefficient A [Pa]
    DL_ATI_EB     : REAL := 7.5;        // Magnus 式系数 B [-] / Magnus coefficient B
    DL_ATI_EC     : REAL := 237.3;      // Magnus 式系数 C [℃] / Magnus coefficient C [degC]
    DL_ATI_HC_LIM : REAL := 0.5;        // 碳氢许可 [ppm] / Hydrocarbon allowance [ppm]
    DL_ATI_DP_MIN : REAL := -100.0;     // 露点下限 [℃] / Dew point floor [degC]
    DL_ATI_DP_MAX : REAL := 40.0;       // 露点上限 [℃] / Dew point ceiling [degC]
    DL_ATI_CHAIN  : REAL := 0.01;       // 折算链闭合容差 [K] / Chain closure tolerance [K]
    DL_ATI_EPS    : REAL := 1.0E-6;     // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜出口预置安全值（不可信裕度不得进联锁，R19） ----------------------*)
fDewMarginC   := 0.0;                               // 露点裕度安全值 [K] / Safe dew margin
fCo2MarginPct := 0.0;                               // CO2 裕度安全值 [%] / Safe CO2 margin
fHcIndex      := 0.0;                               // 碳氢指数安全值 [-] / Safe hydrocarbon index
bValid        := FALSE;                             // 可信标志预置 FALSE
_fMarginTmp := 0.0;                                 // 意图量安全初值 / Safe intent initialisation
_fCo2Tmp    := 0.0;
_fHcTmp     := 0.0;

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fDewPointC <> fDewPointC) OR (fDewPointSpC <> fDewPointSpC)
            OR (fCo2Ppm <> fCo2Ppm) OR (fCo2SpPpm <> fCo2SpPpm) OR (fHcPpm <> fHcPpm)))
         AND (NOT (((fDewPointC - fDewPointC) <> (fDewPointC - fDewPointC))
                OR ((fDewPointSpC - fDewPointSpC) <> (fDewPointSpC - fDewPointSpC))
                OR ((fCo2Ppm - fCo2Ppm) <> (fCo2Ppm - fCo2Ppm))
                OR ((fCo2SpPpm - fCo2SpPpm) <> (fCo2SpPpm - fCo2SpPpm))
                OR ((fHcPpm - fHcPpm) <> (fHcPpm - fHcPpm))));

(*--- 段 3｜组态域闸：露点在物理区、CO2 许可为正、碳氢非负 --------------------*)
_bDom := (fDewPointC >= DL_ATI_DP_MIN) AND (fDewPointC <= DL_ATI_DP_MAX)
         AND (fDewPointSpC >= DL_ATI_DP_MIN) AND (fDewPointSpC <= DL_ATI_DP_MAX)
         AND (fCo2Ppm >= 0.0) AND (fCo2Ppm <= 1000.0)
         AND (fCo2SpPpm > DL_ATI_EPS) AND (fCo2SpPpm <= 1000.0)
         AND (fHcPpm >= 0.0) AND (fHcPpm <= 100.0)
         AND (DL_ATI_HC_LIM > DL_ATI_EPS);

(*--- 段 4｜意图量计算：℃→ppm→℃ 双向折算 + 三项裕度（不写出口，R22） --------*)
IF _bFin AND _bDom THEN
    (* 正向折算：Magnus 式求饱和水汽分压，再按标准大气压换算体积分数 *)
    _fDenTmp := DL_ATI_EC + fDewPointC;             // 分母（域内恒 > 137 ℃，不会为零）
    _fPwsTmp := DL_ATI_EA * EXPT(10.0, DL_ATI_EB * fDewPointC / _fDenTmp);
    _fPpmTmp := _fPwsTmp / DL_ATI_P0 * 1.0E6;       // 含水量 [ppm(vol)]

    (* 反向折算：ppm → 分压 → 露点，用于自检折算链 *)
    IF _fPpmTmp > DL_ATI_EPS THEN
        _fLgTmp  := LOG((_fPpmTmp / 1.0E6 * DL_ATI_P0) / DL_ATI_EA);
        _fDenTmp := DL_ATI_EB - _fLgTmp;            // 分母（域内恒 > 7.5，不会为零）
        IF ABS(_fDenTmp) > DL_ATI_EPS THEN
            _fTdpChk := DL_ATI_EC * _fLgTmp / _fDenTmp;
        ELSE
            _fTdpChk := DL_ATI_DP_MIN;              // 分母不可用则退到域下限
        END_IF
        _bChain := ABS(_fTdpChk - fDewPointC) <= DL_ATI_CHAIN;
    ELSE
        _fTdpChk := DL_ATI_DP_MIN;
        _bChain  := FALSE;                          // 含水量已低于可解析下限
    END_IF

    (* 设定露点对应的含水量，仅用于头注与诊断口径一致（不出口） *)
    _fDenTmp := DL_ATI_EC + fDewPointSpC;
    _fPpmSp  := DL_ATI_EA * EXPT(10.0, DL_ATI_EB * fDewPointSpC / _fDenTmp) / DL_ATI_P0 * 1.0E6;

    (* 三项裕度 *)
    _fMarginTmp := fDewPointSpC - fDewPointC;       // 露点裕度 [K]（实测更干 → 正值）
    _fCo2Tmp    := (fCo2SpPpm - fCo2Ppm) / fCo2SpPpm * 100.0;   // CO2 裕度 [%]
    _fHcTmp     := fHcPpm / DL_ATI_HC_LIM;          // 碳氢残留指数 [-]
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fPwsTmp <> _fPwsTmp) OR (_fPpmTmp <> _fPpmTmp) OR (_fLgTmp <> _fLgTmp)
             OR (_fTdpChk <> _fTdpChk) OR (_fMarginTmp <> _fMarginTmp) OR (_fCo2Tmp <> _fCo2Tmp)
             OR (_fHcTmp <> _fHcTmp) OR (_fDenTmp <> _fDenTmp) OR (_fPpmSp <> _fPpmSp)))
            AND (NOT (((_fPwsTmp - _fPwsTmp) <> (_fPwsTmp - _fPwsTmp))
                   OR ((_fPpmTmp - _fPpmTmp) <> (_fPpmTmp - _fPpmTmp))
                   OR ((_fLgTmp - _fLgTmp) <> (_fLgTmp - _fLgTmp))
                   OR ((_fTdpChk - _fTdpChk) <> (_fTdpChk - _fTdpChk))
                   OR ((_fMarginTmp - _fMarginTmp) <> (_fMarginTmp - _fMarginTmp))
                   OR ((_fCo2Tmp - _fCo2Tmp) <> (_fCo2Tmp - _fCo2Tmp))
                   OR ((_fHcTmp - _fHcTmp) <> (_fHcTmp - _fHcTmp))
                   OR ((_fDenTmp - _fDenTmp) <> (_fDenTmp - _fDenTmp))
                   OR ((_fPpmSp - _fPpmSp) <> (_fPpmSp - _fPpmSp))));

(*--- 段 6｜唯一裁决与单点出口（可信才下发，否则维持段 1 的安全值） ----------*)
IF _bFin AND _bDom AND _bOutFin AND _bChain THEN
    fDewMarginC   := _fMarginTmp;                   // 露点裕度唯一写点 [K] / Single dew-margin write
    fCo2MarginPct := _fCo2Tmp;                      // CO2 裕度唯一写点 [%] / Single CO2-margin write
    fHcIndex      := _fHcTmp;                       // 碳氢指数唯一写点 [-] / Single hydrocarbon write
    bValid        := TRUE;                          // 返回值与可用标志同源 / Return value shares the validity source
ELSE
    fDewMarginC   := 0.0;                           // 不可信：维持安全值 / Untrusted: keep the safe value
    fCo2MarginPct := 0.0;
    fHcIndex      := 0.0;
    bValid        := FALSE;
END_IF
FC_DL_AsuTraceImpurityCalc := bValid;               // FC 本体返回值 = 可信标志 / Body return equals the validity flag
END_FUNCTION
