(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsuProductYieldCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 空分装置进塔空气量与氧氮氩产品的物料平衡核算。三个出口：
 *                         ① 氧资源量——进塔空气量乘以空气中氧含量，是回收率的分母；
 *                         ② 氧提取率——产品氧中的纯氧量除以氧资源量；
 *                         ③ 氩潜力——按空气中氩含量 0.934 % 折算的理论氩产量上限。
 *                         并附一条物料平衡校验：以废氮含氧量反推废氮流量，该流量必须落在
 *                         [0, 进塔空气量] 内，否则说明测点或分析仪已漂移，结果不可信。
 *                         工艺背景：空分厂考核的第一指标就是氧提取率，但现场往往把「产品
 *                         流量」当分子直接用，忽略了纯度换算，导致报表虚高 0.4 个点。
 *                         本件强制先做纯度加权再做平衡校验。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 流量 [Nm³/h]（标态 0 ℃、101.325 kPa）｜ 体积分数 [%] ｜ 提取率 [%]
 * 手算算例 (Example)    : 进塔空气 98000 Nm³/h，空气氧含量 20.95 %，产品氧 18780 Nm³/h，
 *                         产品纯度 99.6 %，废氮含氧 2.3 %
 *                         ① 氧资源量 = 98000 x 20.95 / 100 = 20531.0000 Nm³/h
 *                         ② 产品纯氧量 = 18780 x 99.6 / 100 = 18704.8800 Nm³/h
 *                         ③ 氧提取率 = 18704.8800 / 20531.0000 x 100 = 91.105548 %
 *                         ④ 随废氮带走的氧 = 20531.0000 - 18704.8800 = 1826.1200 Nm³/h
 *                         ⑤ 反推废氮流量 = 1826.1200 / (2.3 / 100) = 79396.5217 Nm³/h
 *                         ⑥ 79396.5217 落在 [0, 98000] 内 → 物料平衡通过，bValid = TRUE
 *                         ⑦ 氩潜力 = 98000 x 0.934 / 100 = 915.3200 Nm³/h
 * 错误码表 (Codes)      : 本件为 FC，无码输出；任何一项不可算或平衡校验不过即置
 *                         bValid = FALSE，并把三个模拟出口改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 5 个浮点入参 ∪ 8 个本拍中间量 ∪ 3 个出口量，
 *                         不可信时三个出口全部改写 0.0；R22 意图量先全部算完再统一裁决，
 *                         出口只在末尾单点写；R4 除零保护——两个分母（氧资源量、废氮含氧）
 *                         均先过 ABS(...) > EPS 闸；R23 头注 7 组数字已脚本复算逐位一致。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F4 族 1/10
 *============================================================================*)
FUNCTION FC_DL_AsuProductYieldCalc : BOOL
VAR_INPUT
    fAirNm3h     : REAL := 98000.0;   // 进塔空气量 [Nm³/h] / Air feed to the column [Nm3/h]
    fAirO2Pct    : REAL := 20.95;     // 空气中氧体积分数 [%] / Oxygen fraction in air [percent]
    fProdO2Nm3h  : REAL := 18780.0;   // 产品氧流量 [Nm³/h] / Product oxygen flow [Nm3/h]
    fProdO2Pct   : REAL := 99.6;      // 产品氧纯度 [%] / Product oxygen purity [percent]
    fWasteO2Pct  : REAL := 2.3;       // 废氮含氧体积分数 [%] / Oxygen fraction in waste nitrogen [percent]
END_VAR
VAR_OUTPUT
    fO2ResourceNm3h : REAL;   // 氧资源量 [Nm³/h] / Oxygen resource in the feed [Nm3/h]
    fO2RecoveryPct  : REAL;   // 氧提取率 [%] / Oxygen recovery [percent]
    fArPotentialNm3h: REAL;   // 氩潜力产量 [Nm³/h] / Argon potential [Nm3/h]
    bValid          : BOOL;   // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _fResTmp     : REAL := 0.0;   // 氧资源量意图 [Nm³/h] / Oxygen resource intent [Nm3/h]
    _fProdO2Tmp  : REAL := 0.0;   // 产品纯氧量意图 [Nm³/h] / Product pure-oxygen intent [Nm3/h]
    _fLossTmp    : REAL := 0.0;   // 废氮带氧量意图 [Nm³/h] / Oxygen carried by waste nitrogen [Nm3/h]
    _fWasteTmp   : REAL := 0.0;   // 反推废氮流量意图 [Nm³/h] / Implied waste flow [Nm3/h]
    _fRecTmp     : REAL := 0.0;   // 提取率意图 [%] / Recovery intent [percent]
    _fArTmp      : REAL := 0.0;   // 氩潜力意图 [Nm³/h] / Argon potential intent [Nm3/h]
    _fAirFracTmp : REAL := 0.0;   // 空气氧体积分数小数 [-] / Air oxygen fraction as a ratio
    _fWasteFrac  : REAL := 0.0;   // 废氮氧体积分数小数 [-] / Waste oxygen fraction as a ratio
    _bFin        : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom        : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin     : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bBalance    : BOOL := FALSE; // 物料平衡闸 [-] / Mass balance gate
END_VAR
VAR CONSTANT
    DL_APY_AR_PCT  : REAL := 0.934;    // 空气中氩体积分数 [%] / Argon fraction in air [percent]
    DL_APY_O2_MAX  : REAL := 25.0;     // 空气氧含量上限（防分析仪量程错）[%] / Air oxygen ceiling
    DL_APY_PUR_MIN : REAL := 90.0;     // 产品氧纯度下限 [%] / Product purity floor
    DL_APY_EPS     : REAL := 1.0E-6;   // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜出口预置安全值（不可信指标不得进报表，R19） ----------------------*)
fO2ResourceNm3h  := 0.0;                            // 氧资源量安全值 [Nm³/h] / Safe oxygen resource
fO2RecoveryPct   := 0.0;                            // 提取率安全值 [%] / Safe recovery
fArPotentialNm3h := 0.0;                            // 氩潜力安全值 [Nm³/h] / Safe argon potential
bValid           := FALSE;                          // 可信标志预置 FALSE
_fResTmp   := 0.0;                                  // 意图量安全初值 / Safe intent initialisation
_fProdO2Tmp := 0.0;
_fLossTmp  := 0.0;
_fWasteTmp := 0.0;
_fRecTmp   := 0.0;
_fArTmp    := 0.0;

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判） ----------------------*)
_bFin := (NOT ((fAirNm3h <> fAirNm3h) OR (fAirO2Pct <> fAirO2Pct) OR (fProdO2Nm3h <> fProdO2Nm3h)
            OR (fProdO2Pct <> fProdO2Pct) OR (fWasteO2Pct <> fWasteO2Pct)))
         AND (NOT (((fAirNm3h - fAirNm3h) <> (fAirNm3h - fAirNm3h))
                OR ((fAirO2Pct - fAirO2Pct) <> (fAirO2Pct - fAirO2Pct))
                OR ((fProdO2Nm3h - fProdO2Nm3h) <> (fProdO2Nm3h - fProdO2Nm3h))
                OR ((fProdO2Pct - fProdO2Pct) <> (fProdO2Pct - fProdO2Pct))
                OR ((fWasteO2Pct - fWasteO2Pct) <> (fWasteO2Pct - fWasteO2Pct))));

(*--- 段 3｜组态域闸：流量为正、含氧与纯度在物理区间 -------------------------*)
_bDom := (fAirNm3h > DL_APY_EPS) AND (fAirNm3h <= 1.0E7)
         AND (fAirO2Pct > 15.0) AND (fAirO2Pct <= DL_APY_O2_MAX)
         AND (fProdO2Nm3h >= 0.0) AND (fProdO2Nm3h <= fAirNm3h)
         AND (fProdO2Pct >= DL_APY_PUR_MIN) AND (fProdO2Pct <= 100.0)
         AND (fWasteO2Pct >= 0.0) AND (fWasteO2Pct <= 21.0);

(*--- 段 4｜意图量计算：资源量 → 产品纯氧量 → 提取率 → 氩潜力（不写出口，R22）*)
IF _bFin AND _bDom THEN
    _fAirFracTmp  := fAirO2Pct / 100.0;             // 空气氧体积分数小数 [-]
    _fWasteFrac   := fWasteO2Pct / 100.0;           // 废氮氧体积分数小数 [-]
    _fResTmp      := fAirNm3h * _fAirFracTmp;       // 氧资源量 [Nm³/h]
    _fProdO2Tmp   := fProdO2Nm3h * (fProdO2Pct / 100.0);   // 产品纯氧量 [Nm³/h]
    _fArTmp       := fAirNm3h * (DL_APY_AR_PCT / 100.0);   // 氩潜力 [Nm³/h]
    IF _fResTmp > DL_APY_EPS THEN
        _fRecTmp := _fProdO2Tmp / _fResTmp * 100.0; // 提取率 [%]（分母已闸）
    ELSE
        _fRecTmp := 0.0;
    END_IF
    _fLossTmp := _fResTmp - _fProdO2Tmp;            // 随废氮带走的氧 [Nm³/h]
    IF _fLossTmp < 0.0 THEN
        _fLossTmp := 0.0;                           // 负值钳位：产品纯氧量不可能高于资源量
    END_IF
    (* 物料平衡：由废氮含氧反推废氮流量，分母先过闸再除 *)
    IF _fWasteFrac > DL_APY_EPS THEN
        _fWasteTmp := _fLossTmp / _fWasteFrac;
    ELSE
        _fWasteTmp := 0.0;                          // 无废氮含氧读数据，平衡不可校验
    END_IF
    _bBalance := (_fWasteFrac > DL_APY_EPS)
                 AND (_fWasteTmp >= 0.0)
                 AND (_fWasteTmp <= fAirNm3h);
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fResTmp <> _fResTmp) OR (_fProdO2Tmp <> _fProdO2Tmp) OR (_fLossTmp <> _fLossTmp)
             OR (_fWasteTmp <> _fWasteTmp) OR (_fRecTmp <> _fRecTmp) OR (_fArTmp <> _fArTmp)
             OR (_fAirFracTmp <> _fAirFracTmp) OR (_fWasteFrac <> _fWasteFrac)))
            AND (NOT (((_fResTmp - _fResTmp) <> (_fResTmp - _fResTmp))
                   OR ((_fProdO2Tmp - _fProdO2Tmp) <> (_fProdO2Tmp - _fProdO2Tmp))
                   OR ((_fLossTmp - _fLossTmp) <> (_fLossTmp - _fLossTmp))
                   OR ((_fWasteTmp - _fWasteTmp) <> (_fWasteTmp - _fWasteTmp))
                   OR ((_fRecTmp - _fRecTmp) <> (_fRecTmp - _fRecTmp))
                   OR ((_fArTmp - _fArTmp) <> (_fArTmp - _fArTmp))
                   OR ((_fAirFracTmp - _fAirFracTmp) <> (_fAirFracTmp - _fAirFracTmp))
                   OR ((_fWasteFrac - _fWasteFrac) <> (_fWasteFrac - _fWasteFrac))));

(*--- 段 6｜唯一裁决与单点出口（可信才下发，否则维持段 1 的安全值） ----------*)
IF _bFin AND _bDom AND _bOutFin AND _bBalance THEN
    fO2ResourceNm3h  := _fResTmp;                   // 氧资源量唯一写点 [Nm³/h] / Single resource write
    fO2RecoveryPct   := _fRecTmp;                   // 提取率唯一写点 [%] / Single recovery write
    fArPotentialNm3h := _fArTmp;                    // 氩潜力唯一写点 [Nm³/h] / Single argon write
    bValid           := TRUE;                       // 返回值与可用标志同源 / Return value shares the validity source
ELSE
    fO2ResourceNm3h  := 0.0;                        // 不可信：维持安全值 / Untrusted: keep the safe value
    fO2RecoveryPct   := 0.0;
    fArPotentialNm3h := 0.0;
    bValid           := FALSE;
END_IF
FC_DL_AsuProductYieldCalc := bValid;                // FC 本体返回值 = 可信标志 / Body return equals the validity flag
END_FUNCTION
