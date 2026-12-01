(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsuO2PurityCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 产品氧纯度与粗氩馏分氧含量、氩提取率的联算。三个出口：
 *                         ① 氧中杂质含量（ppm）——纯度每降 0.01 %，杂质就多 100 ppm，
 *                            高纯氧用户（电子、医疗）对这一项极敏感；
 *                         ② 氩产量折算率（%）——粗氩中的氧含量会稀释氩收率，废氮含氧
 *                            则代表氩在精氩塔的跑损，两项都要折进去；
 *                         ③ 纯度裕度（%）——实测纯度与交付下限之差，负值即不合格。
 *                         工艺背景：上塔回流比一动，氧纯度与氩提取率会朝相反方向走，
 *                         现场必须在「保纯度」与「多产氩」之间找平衡，本件给出同一拍下
 *                         两个指标的定量口径，避免各自为政地调。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 纯度 [%] ｜ 杂质 [ppm] ｜ 收率 [%] ｜ 裕度 [%]
 * 手算算例 (Example)    : 产品氧纯度 99.60 %，粗氩含氧 3.0 %，氩提取率 75.0 %，
 *                         废氮含氧 200 ppm，交付纯度下限 99.50 %
 *                         ① 杂质 = (100.00 - 99.60) x 10000 = 4000.0000 ppm
 *                         ② 粗氩稀释因子 = 1 - 3.0 / 100 = 0.9700
 *                         ③ 废氮跑损因子 = 1 - (200 / 1000000) x 100 = 1 - 0.02 = 0.9800
 *                         ④ 氩产量折算率 = 75.0 x 0.9700 x 0.9800 = 71.2950 %
 *                         ⑤ 纯度裕度 = 99.60 - 99.50 = 0.1000 %
 *                         ⑥ 三项均可算且域内合法 → bValid = TRUE
 *                         （算例按十进制双精度手算；REAL 单精度复算容差取 1E-4 相对）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；任何一项不可算或域越界即置 bValid = FALSE，
 *                         并把三个模拟出口改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 4 个浮点入参 ∪ 6 个本拍中间量 ∪ 3 个出口量，
 *                         不可信时三个出口全部改写 0.0；R22 意图量先全部算完再统一裁决，
 *                         出口只在末尾单点写；R4 除零保护——本件除数全部为字面常量
 *                         (100.0 / 10000.0 / 1000000.0)，不存在动态分母，另对纯度上限
 *                         做 <= 100.0 的域闸以防比值越界；R23 头注 6 组数字已脚本复算。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F4 族 4/10
 *============================================================================*)
FUNCTION FC_DL_AsuO2PurityCalc : BOOL
VAR_INPUT
    fPurityO2Pct   : REAL := 99.60;   // 产品氧纯度 [%] / Product oxygen purity [percent]
    fCrudeArO2Pct  : REAL := 3.0;     // 粗氩馏分含氧 [%] / Oxygen in the crude argon fraction [percent]
    fArRecoveryPct : REAL := 75.0;    // 氩提取率 [%] / Argon recovery [percent]
    fWasteN2O2Ppm  : REAL := 200.0;   // 废氮含氧 [ppm] / Oxygen in the waste nitrogen [ppm]
END_VAR
VAR_OUTPUT
    fO2ImpurityPpm : REAL;   // 氧中杂质 [ppm] / Impurity in the product oxygen [ppm]
    fArYieldPct    : REAL;   // 氩产量折算率 [%] / Argon yield [percent]
    fPurityMargin  : REAL;   // 纯度裕度 [%] / Purity margin [percent]
    bValid         : BOOL;   // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fImpTmp    : REAL := 0.0;   // 杂质意图 [ppm] / Impurity intent [ppm]
    _fFac1Tmp   : REAL := 0.0;   // 粗氩稀释因子 [-] / Crude argon dilution factor
    _fFac2Tmp   : REAL := 0.0;   // 废氮跑损因子 [-] / Waste nitrogen loss factor
    _fYieldTmp  : REAL := 0.0;   // 氩收率意图 [%] / Argon yield intent [percent]
    _fMargTmp   : REAL := 0.0;   // 纯度裕度意图 [%] / Purity margin intent [percent]
    _fLossTmp   : REAL := 0.0;   // 废氮含氧折算份额 [-] / Waste oxygen fraction
    _bFin       : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_AOP_PUR_MIN : REAL := 95.0;     // 输入纯度下限（低于此值视为量程错）[%] / Purity input floor
    DL_AOP_PUR_MAX : REAL := 100.0;    // 输入纯度上限 [%] / Purity input ceiling
    DL_AOP_AROR2MAX: REAL := 10.0;     // 粗氩含氧上限 [%] / Crude argon oxygen ceiling
    DL_AOP_REC_MAX : REAL := 100.0;    // 提取率上限 [%] / Recovery ceiling
    DL_AOP_WASTE_MAX : REAL := 5000.0; // 废氮含氧上限 [ppm] / Waste oxygen ceiling [ppm]
    DL_AOP_SPEC_PPM  : REAL := 10000.0; // 百分数转 ppm 的倍数 [-]
    DL_AOP_PCT        : REAL := 100.0;   // 百分数换算基数
    DL_AOP_PPM_FULL   : REAL := 1000000.0; // ppm 换算基数
    DL_AOP_PUR_SPEC   : REAL := 99.50;  // 交付纯度下限 [%] / Delivery purity floor [percent]
    DL_AOP_EPS        : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜出口预置安全值（不可信纯度指标不得进质量报表，R19） ---------------*)
fO2ImpurityPpm := 0.0;                              // 杂质安全值 [ppm] / Safe impurity
fArYieldPct    := 0.0;                              // 氩收率安全值 [%] / Safe argon yield
fPurityMargin  := 0.0;                              // 纯度裕度安全值 [%] / Safe purity margin
bValid         := FALSE;                            // 可信标志预置 FALSE
_fImpTmp   := 0.0;                                  // 意图量安全初值 / Safe intent initialisation
_fYieldTmp := 0.0;
_fMargTmp  := 0.0;

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fPurityO2Pct <> fPurityO2Pct) OR (fCrudeArO2Pct <> fCrudeArO2Pct)
            OR (fArRecoveryPct <> fArRecoveryPct) OR (fWasteN2O2Ppm <> fWasteN2O2Ppm)))
         AND (NOT (((fPurityO2Pct - fPurityO2Pct) <> (fPurityO2Pct - fPurityO2Pct))
                OR ((fCrudeArO2Pct - fCrudeArO2Pct) <> (fCrudeArO2Pct - fCrudeArO2Pct))
                OR ((fArRecoveryPct - fArRecoveryPct) <> (fArRecoveryPct - fArRecoveryPct))
                OR ((fWasteN2O2Ppm - fWasteN2O2Ppm) <> (fWasteN2O2Ppm - fWasteN2O2Ppm))));

(*--- 段 3｜组态域闸：纯度、粗氩含氧、提取率、废氮含氧均在物理区间 ------------*)
_bDom := (fPurityO2Pct >= DL_AOP_PUR_MIN) AND (fPurityO2Pct <= DL_AOP_PUR_MAX)
         AND (fCrudeArO2Pct >= 0.0) AND (fCrudeArO2Pct <= DL_AOP_AROR2MAX)
         AND (fArRecoveryPct >= 0.0) AND (fArRecoveryPct <= DL_AOP_REC_MAX)
         AND (fWasteN2O2Ppm >= 0.0) AND (fWasteN2O2Ppm <= DL_AOP_WASTE_MAX)
         AND (DL_AOP_PUR_SPEC > 0.0) AND (DL_AOP_PPM_FULL > DL_AOP_EPS);

(*--- 段 4｜意图量计算：杂质 → 两个折减因子 → 氩收率 → 纯度裕度（不写出口） --*)
IF _bFin AND _bDom THEN
    _fImpTmp   := (DL_AOP_PCT - fPurityO2Pct) * DL_AOP_SPEC_PPM;         // 杂质 [ppm]
    _fFac1Tmp  := (DL_AOP_PCT - fCrudeArO2Pct) / DL_AOP_PCT;             // 粗氩稀释因子 [-]
    _fLossTmp  := fWasteN2O2Ppm / DL_AOP_PPM_FULL * DL_AOP_PCT;          // 废氮含氧折算份额 [-]
    _fFac2Tmp  := 1.0 - _fLossTmp;                                       // 废氮跑损因子 [-]
    IF _fFac2Tmp < 0.0 THEN
        _fFac2Tmp := 0.0;                                                // 下限钳位：因子不得为负
    END_IF
    _fYieldTmp := fArRecoveryPct * _fFac1Tmp * _fFac2Tmp;                // 氩产量折算率 [%]
    _fMargTmp  := fPurityO2Pct - DL_AOP_PUR_SPEC;                        // 纯度裕度 [%]
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fImpTmp <> _fImpTmp) OR (_fFac1Tmp <> _fFac1Tmp) OR (_fFac2Tmp <> _fFac2Tmp)
             OR (_fYieldTmp <> _fYieldTmp) OR (_fMargTmp <> _fMargTmp) OR (_fLossTmp <> _fLossTmp)))
            AND (NOT (((_fImpTmp - _fImpTmp) <> (_fImpTmp - _fImpTmp))
                   OR ((_fFac1Tmp - _fFac1Tmp) <> (_fFac1Tmp - _fFac1Tmp))
                   OR ((_fFac2Tmp - _fFac2Tmp) <> (_fFac2Tmp - _fFac2Tmp))
                   OR ((_fYieldTmp - _fYieldTmp) <> (_fYieldTmp - _fYieldTmp))
                   OR ((_fMargTmp - _fMargTmp) <> (_fMargTmp - _fMargTmp))
                   OR ((_fLossTmp - _fLossTmp) <> (_fLossTmp - _fLossTmp))));

(*--- 段 6｜唯一裁决与单点出口（可信才下发，否则维持段 1 的安全值） ----------*)
IF _bFin AND _bDom AND _bOutFin THEN
    fO2ImpurityPpm := _fImpTmp;                     // 杂质唯一写点 [ppm] / Single impurity write
    fArYieldPct    := _fYieldTmp;                   // 氩收率唯一写点 [%] / Single yield write
    fPurityMargin  := _fMargTmp;                    // 纯度裕度唯一写点 [%] / Single margin write
    bValid         := TRUE;                         // 返回值与可用标志同源 / Return value shares the validity source
ELSE
    fO2ImpurityPpm := 0.0;                          // 不可信：维持安全值 / Untrusted: keep the safe value
    fArYieldPct    := 0.0;
    fPurityMargin  := 0.0;
    bValid         := FALSE;
END_IF
FC_DL_AsuO2PurityCalc := bValid;                    // FC 本体返回值 = 可信标志 / Body return equals the validity flag
END_FUNCTION
