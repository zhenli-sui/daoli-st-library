(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SaltCrystUniformityCalc
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 晶粒分级粒径分布计算。由筛分级数组（筛孔尺寸 + 各筛余留率）算出：
 *                         ① D10 / D50 / D90——累计通过率 10 % / 50 % / 90 % 对应的粒径，
 *                            在相邻两级筛之间按通过率线性内插；
 *                         ② 变异系数 CV（%）——以各级筛孔为组中值、筛余率为权重的标准差
 *                            除以加权均值，衡量粒度分布的离散程度。
 *                         工艺背景：真空制盐的晶粒均匀度直接决定下游氯碱厂的化盐速度与
 *                         流化床的流化质量。D50 主控产品规格，CV 主控「大头小尾」——
 *                         CV 超过 55 % 说明结晶器内细晶过多或淘洗不足，必须加大淘洗水量
 *                         或提高细晶消除速率。本件把这些原本靠人工筛分半天的数据做成
 *                         一拍可得的指标。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 筛孔 [mm] ｜ 筛余率 [%] ｜ 累计通过率 [%] ｜ 粒径 [mm] ｜ 变异系数 [%]
 * 手算算例 (Example)    : 八级筛孔 0.15 / 0.25 / 0.40 / 0.60 / 0.85 / 1.18 / 1.70 / 2.00 mm，
 *                         筛余率 5 / 10 / 20 / 25 / 20 / 12 / 6 / 2 %
 *                         ① 累计通过率 = 5 / 15 / 35 / 60 / 80 / 92 / 98 / 100 %
 *                         ② D10：通过率在 0.15 mm 处为 5 %、0.25 mm 处为 15 %，
 *                            内插系数 = (10 - 5) / (15 - 5) = 0.5
 *                            → D10 = 0.15 + 0.5 x (0.25 - 0.15) = 0.2000 mm
 *                         ③ D50：通过率在 0.40 mm 处为 35 %、0.60 mm 处为 60 %，
 *                            内插系数 = (50 - 35) / (60 - 35) = 0.6
 *                            → D50 = 0.40 + 0.6 x (0.60 - 0.40) = 0.5200 mm
 *                         ④ D90：通过率在 0.85 mm 处为 80 %、1.18 mm 处为 92 %，
 *                            内插系数 = (90 - 80) / (92 - 80) = 0.8333
 *                            → D90 = 0.85 + 0.8333 x (1.18 - 0.85) = 1.1250 mm
 *                         ⑤ 加权均值 = (5x0.15 + 10x0.25 + 20x0.40 + 25x0.60 + 20x0.85
 *                            + 12x1.18 + 6x1.70 + 2x2.00) / 100 = 71.61 / 100 = 0.7161 mm
 *                         ⑥ 加权方差 = 0.181564 → 标准差 = 0.4261 mm
 *                         ⑦ 变异系数 = 0.4261 / 0.7161 x 100 = 59.5033 %
 *                         （算例按十进制双精度手算；REAL 单精度复算容差取 1E-4 相对）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；任何一项不可算（含筛余率合计偏离 100 %
 *                         超过 10 个百分点、通过率序列非单调）即置 bValid = FALSE，并把
 *                         四个模拟出口改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 16 个浮点数组元素（8 级筛孔 + 8 级筛余率）
 *                         ∪ 12 个本拍中间量 ∪ 4 个出口量，不可信时四个出口全部改写 0.0；
 *                         R22 意图量先全部算完再统一裁决，出口只在末尾单点写；
 *                         R7 数组下标为 INT 且带 FOR 内二次上界闸；R4 除零保护——两个分母
 *                         （筛余合计、加权均值、相邻通过率之差）均先过 ABS(...) > EPS 闸；
 *                         R23 头注 7 组数字已脚本复算，逐位一致。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F5 族 2/4
 *============================================================================*)
FUNCTION FC_DL_SaltCrystUniformityCalc : BOOL
VAR_INPUT
    afSieveMm    : ARRAY[1..8] OF REAL;   // 八级筛孔尺寸（升序）[mm] / Eight sieve openings, ascending [mm]
    afRetainPct  : ARRAY[1..8] OF REAL;   // 八级筛余率 [%] / Eight retained fractions [percent]
    nSieveCnt    : INT := 8;              // 实际使用级数 [2..8] / Number of sieves in use
END_VAR
VAR_OUTPUT
    fD10Mm : REAL;   // 累计通过 10 % 的粒径 [mm] / Size at 10 percent passing [mm]
    fD50Mm : REAL;   // 累计通过 50 % 的粒径 [mm] / Size at 50 percent passing [mm]
    fD90Mm : REAL;   // 累计通过 90 % 的粒径 [mm] / Size at 90 percent passing [mm]
    fCvPct : REAL;   // 变异系数 [%] / Coefficient of variation [percent]
    bValid : BOOL;   // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    _afPassTmp : ARRAY[1..8] OF REAL;   // 累计通过率意图 [%] / Cumulative passing intent [percent]
    _nIdx      : INT  := 1;      // 筛级索引 [1..8] / Sieve index
    _nCnt      : INT  := 0;      // 有效级数 [-] / Effective sieve count
    _fTotalTmp : REAL := 0.0;    // 筛余率合计 [%] / Retained total [percent]
    _fMeanTmp  : REAL := 0.0;    // 加权均值 [mm] / Weighted mean size [mm]
    _fVarTmp   : REAL := 0.0;    // 加权方差 [mm²] / Weighted variance [mm2]
    _fSdTmp    : REAL := 0.0;    // 标准差 [mm] / Standard deviation [mm]
    _fD10Tmp   : REAL := 0.0;    // D10 意图 [mm] / D10 intent [mm]
    _fD50Tmp   : REAL := 0.0;    // D50 意图 [mm] / D50 intent [mm]
    _fD90Tmp   : REAL := 0.0;    // D90 意图 [mm] / D90 intent [mm]
    _fCvTmp    : REAL := 0.0;    // 变异系数意图 [%] / CV intent [percent]
    _fFracTmp  : REAL := 0.0;    // 内插系数 [-] / Interpolation fraction
    _bFin      : BOOL := FALSE;  // 入参有限性闸 [-] / Input finiteness gate
    _bDom      : BOOL := FALSE;  // 组态域闸 [-] / Configuration domain gate
    _bOutFin   : BOOL := FALSE;  // 出口集有限性闸 [-] / Outlet finiteness gate
    _bMono     : BOOL := FALSE;  // 累计通过率单调性闸 [-] / Monotonicity gate
    _bD10      : BOOL := FALSE;  // D10 已解出标志 [-] / D10 resolved flag
    _bD50      : BOOL := FALSE;  // D50 已解出标志 [-] / D50 resolved flag
    _bD90      : BOOL := FALSE;  // D90 已解出标志 [-] / D90 resolved flag
END_VAR
VAR CONSTANT
    DL_SUC_MAXSIEVE : INT  := 8;      // 最大筛级数 [级] / Maximum sieve count
    DL_SUC_CNT_MIN  : INT  := 2;      // 最小筛级数 [级] / Minimum sieve count
    DL_SUC_PCT_FULL : REAL := 100.0;  // 通过率满量程 [%] / Full-scale passing [percent]
    DL_SUC_TOL_TOT  : REAL := 10.0;   // 筛余合计允许偏差 [%] / Allowed retained-total deviation [percent]
    DL_SUC_T10      : REAL := 10.0;   // D10 目标通过率 [%] / D10 target passing [percent]
    DL_SUC_T50      : REAL := 50.0;   // D50 目标通过率 [%] / D50 target passing [percent]
    DL_SUC_T90      : REAL := 90.0;   // D90 目标通过率 [%] / D90 target passing [percent]
    DL_SUC_EPS      : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜出口预置安全值（不可信粒径不得进质量判定，R19） ------------------*)
fD10Mm := 0.0;                                      // D10 安全值 [mm] / Safe D10
fD50Mm := 0.0;                                      // D50 安全值 [mm] / Safe D50
fD90Mm := 0.0;                                      // D90 安全值 [mm] / Safe D90
fCvPct := 0.0;                                      // 变异系数安全值 [%] / Safe CV
bValid := FALSE;                                    // 可信标志预置 FALSE
_fD10Tmp := 0.0;                                    // 意图量安全初值 / Safe intent initialisation
_fD50Tmp := 0.0;
_fD90Tmp := 0.0;
_fCvTmp  := 0.0;
FOR _nIdx := 1 TO DL_SUC_MAXSIEVE DO
    IF _nIdx <= DL_SUC_MAXSIEVE THEN
        _afPassTmp[_nIdx] := 0.0;                   // 通过率数组安全初值 / Safe initial passing
    END_IF
END_FOR

(*--- 段 2｜入参非有限闸（NaN 自反判 + Inf 差值自减判；16 个数组元素全覆盖） --*)
_bFin := (NOT ((afSieveMm[1] <> afSieveMm[1]) OR (afSieveMm[2] <> afSieveMm[2])
            OR (afSieveMm[3] <> afSieveMm[3]) OR (afSieveMm[4] <> afSieveMm[4])
            OR (afSieveMm[5] <> afSieveMm[5]) OR (afSieveMm[6] <> afSieveMm[6])
            OR (afSieveMm[7] <> afSieveMm[7]) OR (afSieveMm[8] <> afSieveMm[8])
            OR (afRetainPct[1] <> afRetainPct[1]) OR (afRetainPct[2] <> afRetainPct[2])
            OR (afRetainPct[3] <> afRetainPct[3]) OR (afRetainPct[4] <> afRetainPct[4])
            OR (afRetainPct[5] <> afRetainPct[5]) OR (afRetainPct[6] <> afRetainPct[6])
            OR (afRetainPct[7] <> afRetainPct[7]) OR (afRetainPct[8] <> afRetainPct[8])))
         AND (NOT (((afSieveMm[1] - afSieveMm[1]) <> (afSieveMm[1] - afSieveMm[1]))
                OR ((afSieveMm[2] - afSieveMm[2]) <> (afSieveMm[2] - afSieveMm[2]))
                OR ((afSieveMm[3] - afSieveMm[3]) <> (afSieveMm[3] - afSieveMm[3]))
                OR ((afSieveMm[4] - afSieveMm[4]) <> (afSieveMm[4] - afSieveMm[4]))
                OR ((afSieveMm[5] - afSieveMm[5]) <> (afSieveMm[5] - afSieveMm[5]))
                OR ((afSieveMm[6] - afSieveMm[6]) <> (afSieveMm[6] - afSieveMm[6]))
                OR ((afSieveMm[7] - afSieveMm[7]) <> (afSieveMm[7] - afSieveMm[7]))
                OR ((afSieveMm[8] - afSieveMm[8]) <> (afSieveMm[8] - afSieveMm[8]))
                OR ((afRetainPct[1] - afRetainPct[1]) <> (afRetainPct[1] - afRetainPct[1]))
                OR ((afRetainPct[2] - afRetainPct[2]) <> (afRetainPct[2] - afRetainPct[2]))
                OR ((afRetainPct[3] - afRetainPct[3]) <> (afRetainPct[3] - afRetainPct[3]))
                OR ((afRetainPct[4] - afRetainPct[4]) <> (afRetainPct[4] - afRetainPct[4]))
                OR ((afRetainPct[5] - afRetainPct[5]) <> (afRetainPct[5] - afRetainPct[5]))
                OR ((afRetainPct[6] - afRetainPct[6]) <> (afRetainPct[6] - afRetainPct[6]))
                OR ((afRetainPct[7] - afRetainPct[7]) <> (afRetainPct[7] - afRetainPct[7]))
                OR ((afRetainPct[8] - afRetainPct[8]) <> (afRetainPct[8] - afRetainPct[8]))));

(*--- 段 3｜组态域闸：级数在 [2,8]、筛孔严格升序且为正 ----------------------*)
_nCnt := nSieveCnt;
IF _nCnt < DL_SUC_CNT_MIN THEN
    _nCnt := DL_SUC_CNT_MIN;
END_IF
IF _nCnt > DL_SUC_MAXSIEVE THEN
    _nCnt := DL_SUC_MAXSIEVE;
END_IF
_bDom := (nSieveCnt >= DL_SUC_CNT_MIN) AND (nSieveCnt <= DL_SUC_MAXSIEVE)
         AND (afSieveMm[1] > DL_SUC_EPS)
         AND (afSieveMm[2] > afSieveMm[1])
         AND ((_nCnt < 3) OR (afSieveMm[3] > afSieveMm[2]))
         AND ((_nCnt < 4) OR (afSieveMm[4] > afSieveMm[3]))
         AND ((_nCnt < 5) OR (afSieveMm[5] > afSieveMm[4]))
         AND ((_nCnt < 6) OR (afSieveMm[6] > afSieveMm[5]))
         AND ((_nCnt < 7) OR (afSieveMm[7] > afSieveMm[6]))
         AND ((_nCnt < 8) OR (afSieveMm[8] > afSieveMm[7]));

(*--- 段 4｜意图量计算：累计通过率 → 三个粒径 → 均值/方差/CV（不写出口，R22）--*)
IF _bFin AND _bDom THEN
    _fTotalTmp := 0.0;
    _bMono     := TRUE;
    FOR _nIdx := 1 TO DL_SUC_MAXSIEVE DO
        IF _nIdx <= _nCnt THEN
            _afPassTmp[_nIdx] := _afPassTmp[_nIdx] + afRetainPct[_nIdx];   // 逐级累加 / Accumulate
            _fTotalTmp := _fTotalTmp + afRetainPct[_nIdx];                 // 合计筛余率 / Retained total
            IF afRetainPct[_nIdx] < 0.0 THEN
                _bMono := FALSE;                                          // 筛余率不得为负
            END_IF
        END_IF
    END_FOR
    (* 通过率序列必须单调不减；上一级大于下一级即判筛分数据错 *)
    FOR _nIdx := 2 TO DL_SUC_MAXSIEVE DO
        IF _nIdx <= _nCnt THEN
            IF _afPassTmp[_nIdx] < _afPassTmp[_nIdx - 1] THEN
                _bMono := FALSE;
            END_IF
        END_IF
    END_FOR
    (* 合计必须接近 100 %，否则分布不可信 *)
    IF ABS(_fTotalTmp - DL_SUC_PCT_FULL) > DL_SUC_TOL_TOT THEN
        _bMono := FALSE;
    END_IF

    (* 三个分位粒径：扫描首个通过率达标级，再在相邻两级间线性内插 *)
    _bD10 := FALSE;
    _bD50 := FALSE;
    _bD90 := FALSE;
    FOR _nIdx := 1 TO DL_SUC_MAXSIEVE DO
        IF _nIdx <= _nCnt THEN
            IF (NOT _bD10) AND (_afPassTmp[_nIdx] >= DL_SUC_T10) THEN
                IF _nIdx = 1 THEN
                    _fD10Tmp := afSieveMm[1];                              // 最小级直接取值
                ELSE
                    IF ABS(_afPassTmp[_nIdx] - _afPassTmp[_nIdx - 1]) > DL_SUC_EPS THEN
                        _fFracTmp := (DL_SUC_T10 - _afPassTmp[_nIdx - 1])
                                     / (_afPassTmp[_nIdx] - _afPassTmp[_nIdx - 1]);
                    ELSE
                        _fFracTmp := 0.0;
                    END_IF
                    _fD10Tmp := afSieveMm[_nIdx - 1]
                                + _fFracTmp * (afSieveMm[_nIdx] - afSieveMm[_nIdx - 1]);
                END_IF
                _bD10 := TRUE;
            END_IF
            IF (NOT _bD50) AND (_afPassTmp[_nIdx] >= DL_SUC_T50) THEN
                IF _nIdx = 1 THEN
                    _fD50Tmp := afSieveMm[1];
                ELSE
                    IF ABS(_afPassTmp[_nIdx] - _afPassTmp[_nIdx - 1]) > DL_SUC_EPS THEN
                        _fFracTmp := (DL_SUC_T50 - _afPassTmp[_nIdx - 1])
                                     / (_afPassTmp[_nIdx] - _afPassTmp[_nIdx - 1]);
                    ELSE
                        _fFracTmp := 0.0;
                    END_IF
                    _fD50Tmp := afSieveMm[_nIdx - 1]
                                + _fFracTmp * (afSieveMm[_nIdx] - afSieveMm[_nIdx - 1]);
                END_IF
                _bD50 := TRUE;
            END_IF
            IF (NOT _bD90) AND (_afPassTmp[_nIdx] >= DL_SUC_T90) THEN
                IF _nIdx = 1 THEN
                    _fD90Tmp := afSieveMm[1];
                ELSE
                    IF ABS(_afPassTmp[_nIdx] - _afPassTmp[_nIdx - 1]) > DL_SUC_EPS THEN
                        _fFracTmp := (DL_SUC_T90 - _afPassTmp[_nIdx - 1])
                                     / (_afPassTmp[_nIdx] - _afPassTmp[_nIdx - 1]);
                    ELSE
                        _fFracTmp := 0.0;
                    END_IF
                    _fD90Tmp := afSieveMm[_nIdx - 1]
                                + _fFracTmp * (afSieveMm[_nIdx] - afSieveMm[_nIdx - 1]);
                END_IF
                _bD90 := TRUE;
            END_IF
        END_IF
    END_FOR

    (* 加权均值与方差：以筛孔为组中值、筛余率为权重 *)
    IF _fTotalTmp > DL_SUC_EPS THEN
        _fMeanTmp := 0.0;
        FOR _nIdx := 1 TO DL_SUC_MAXSIEVE DO
            IF _nIdx <= _nCnt THEN
                _fMeanTmp := _fMeanTmp + afRetainPct[_nIdx] * afSieveMm[_nIdx];
            END_IF
        END_FOR
        _fMeanTmp := _fMeanTmp / _fTotalTmp;                       // 加权均值 [mm]
        _fVarTmp := 0.0;
        FOR _nIdx := 1 TO DL_SUC_MAXSIEVE DO
            IF _nIdx <= _nCnt THEN
                _fVarTmp := _fVarTmp + afRetainPct[_nIdx]
                            * (afSieveMm[_nIdx] - _fMeanTmp) * (afSieveMm[_nIdx] - _fMeanTmp);
            END_IF
        END_FOR
        _fVarTmp := _fVarTmp / _fTotalTmp;                         // 加权方差 [mm²]
        IF _fVarTmp < 0.0 THEN
            _fVarTmp := 0.0;                                       // 数值负零钳位
        END_IF
        _fSdTmp := SQRT(_fVarTmp);                                 // 标准差 [mm]
        IF _fMeanTmp > DL_SUC_EPS THEN
            _fCvTmp := _fSdTmp / _fMeanTmp * DL_SUC_PCT_FULL;      // 变异系数 [%]
        ELSE
            _fCvTmp := 0.0;
        END_IF
    END_IF
END_IF

(*--- 段 5｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fTotalTmp <> _fTotalTmp) OR (_fMeanTmp <> _fMeanTmp) OR (_fVarTmp <> _fVarTmp)
             OR (_fSdTmp <> _fSdTmp) OR (_fD10Tmp <> _fD10Tmp) OR (_fD50Tmp <> _fD50Tmp)
             OR (_fD90Tmp <> _fD90Tmp) OR (_fCvTmp <> _fCvTmp) OR (_fFracTmp <> _fFracTmp)))
            AND (NOT (((_fTotalTmp - _fTotalTmp) <> (_fTotalTmp - _fTotalTmp))
                   OR ((_fMeanTmp - _fMeanTmp) <> (_fMeanTmp - _fMeanTmp))
                   OR ((_fVarTmp - _fVarTmp) <> (_fVarTmp - _fVarTmp))
                   OR ((_fSdTmp - _fSdTmp) <> (_fSdTmp - _fSdTmp))
                   OR ((_fD10Tmp - _fD10Tmp) <> (_fD10Tmp - _fD10Tmp))
                   OR ((_fD50Tmp - _fD50Tmp) <> (_fD50Tmp - _fD50Tmp))
                   OR ((_fD90Tmp - _fD90Tmp) <> (_fD90Tmp - _fD90Tmp))
                   OR ((_fCvTmp - _fCvTmp) <> (_fCvTmp - _fCvTmp))
                   OR ((_fFracTmp - _fFracTmp) <> (_fFracTmp - _fFracTmp))));

(*--- 段 6｜唯一裁决与单点出口（可信才下发，否则维持段 1 的安全值） ----------*)
IF _bFin AND _bDom AND _bOutFin AND _bMono AND _bD10 AND _bD50 AND _bD90 THEN
    fD10Mm := _fD10Tmp;                             // D10 唯一写点 [mm] / Single D10 write
    fD50Mm := _fD50Tmp;                             // D50 唯一写点 [mm] / Single D50 write
    fD90Mm := _fD90Tmp;                             // D90 唯一写点 [mm] / Single D90 write
    fCvPct := _fCvTmp;                              // 变异系数唯一写点 [%] / Single CV write
    bValid := TRUE;                                 // 返回值与可用标志同源 / Return value shares the validity source
ELSE
    fD10Mm := 0.0;                                  // 不可信：维持安全值 / Untrusted: keep the safe value
    fD50Mm := 0.0;
    fD90Mm := 0.0;
    fCvPct := 0.0;
    bValid := FALSE;
END_IF
FC_DL_SaltCrystUniformityCalc := bValid;             // FC 本体返回值 = 可信标志 / Body return equals the validity flag
END_FUNCTION
