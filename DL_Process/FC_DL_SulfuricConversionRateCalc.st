(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SulfuricConversionRateCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC ｜ 复杂度 (Complexity) : C2
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 接触法硫酸转化器三段床层的平衡限幅与综合平衡转化率联算。
 *                         ① 平衡限幅 —— 以最高床温段为基准的温度折算式平衡上限，作为
 *                            给定值的天花板；给定越过平衡线会出现「越加氧越不转化」的
 *                            逆向调节，最终表现为尾气 SO2 穿透。
 *                         ② 综合转化率 —— 三段转化率潜力等权平均后扣除氧量不足惩罚，
 *                            与实测转化率偏差拉大即提示床层失活、旁路或热电偶错位。
 *                         工艺背景：SO2 氧化为可逆放热反应，床温升则动力学加快而平衡
 *                         转化率下降，故本件必须以温度反算上限而非固定 99 %。
 * 入参表 (Inputs)       : afBedTemp 三段床层温度 [degC] 典型 440/470/420
 *                         fSo2In    入口 SO2 体积分数 [%] 典型 8.5
 *                         fO2In     入口 O2 体积分数 [%] 典型 9.0
 * 出参表 (Outputs)      : fConvRate   综合平衡转化率 [%]
 *                         fEquilLimit 平衡限幅 [%]
 *                         bValid      本拍结果可信 [-]
 * 单位 (Units)          : 温度 [degC] ｜ 体积分数 [%] ｜ 转化率 [%] ｜ 温度系数 [%/K]
 * 手算算例 (Example)    : afBedTemp = 440.0 / 470.0 / 420.0 degC，fSo2In = 8.5 %，
 *                         fO2In = 9.0 %，常数 KT = 0.020 %/K，TREF = 450.0 degC，
 *                         TMAXREF = 400.0 degC，APPROACH = 8.750 %，STOICH = 0.550
 *                         ① 最高床温 = 470.0 degC
 *                         ② 平衡限幅 = 100.0 - 0.020 x (470.0 - 400.0) = 98.6000 %
 *                         ③ X0 = 98.6 - 0.020 x 10.0 - 8.750 = 89.6500 %
 *                         ④ X1 = 98.6 - 0.020 x 20.0 - 8.750 = 89.4500 %
 *                         ⑤ X2 = 98.6 - 0.020 x 30.0 - 8.750 = 89.2500 %
 *                         ⑥ 三段平均 = (89.65 + 89.45 + 89.25) / 3.0 = 89.4500 %
 *                         ⑦ 需氧量 = 0.550 x 8.5 = 4.6750 % <= 实测 9.0 % → 惩罚 0.0000
 *                         ⑧ 综合转化率 = 89.4500 - 0.0000 = 89.4500 %，bValid = TRUE
 *                         （算例按十进制手算，LREAL 复算末位差 <= 1E-9）
 * 错误码表 (Codes)      : 本件为 FC，无码输出；入参非有限 / 中间量污染 / 出口越界任一
 *                         成立即 bValid = FALSE，两个模拟出口一律改写安全值 0.0
 * 红线自检 (Redline)    : R19 非有限闸覆盖 2 标量 + 3 数组元素入参 ∪ 6 个中间量 ∪
 *                         2 个出口量；R22 意图量全部算完才进唯一出口裁决段，主体无 RETURN；
 *                         R4 全部除数为字面常量或已钳定正数，无动态零分母
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F1 族 2/10
 *============================================================================*)
FUNCTION FC_DL_SulfuricConversionRateCalc : BOOL
VAR_INPUT
    afBedTemp : ARRAY[0..2] OF LREAL;   // 三段床层温度 [degC] / Bed temperature of three passes [degC]
    fSo2In    : LREAL;                  // 入口 SO2 体积分数 [%] / Inlet SO2 volume fraction [percent]
    fO2In     : LREAL;                  // 入口 O2 体积分数 [%] / Inlet O2 volume fraction [percent]
END_VAR
VAR_OUTPUT
    fConvRate   : LREAL;   // 综合平衡转化率 [%] / Overall equilibrium conversion [percent]
    fEquilLimit : LREAL;   // 平衡限幅 [%] / Equilibrium ceiling [percent]
    bValid      : BOOL;    // 结果可信标志 [-] / Result validity flag
END_VAR
VAR
    i         : INT := 0;     // 床层循环索引 [-] / Bed loop index
    _fBedTmax : LREAL := 0.0; // 最高床温 [degC] / Highest bed temperature [degC]
    _fEquil   : LREAL := 0.0; // 平衡限幅意图 [%] / Equilibrium ceiling intent [percent]
    _fXi      : LREAL := 0.0; // 单段转化率潜力 [%] / Single pass potential [percent]
    _fSum     : LREAL := 0.0; // 三段潜力累加 [%] / Accumulated potential [percent]
    _fAvg     : LREAL := 0.0; // 三段算术平均 [%] / Arithmetic mean [percent]
    _fNeedO2  : LREAL := 0.0; // 化学计量需氧量 [%] / Stoichiometric O2 demand [percent]
    _fPenalty : LREAL := 0.0; // 氧量不足惩罚 [%] / O2 deficiency penalty [percent]
    _fConv    : LREAL := 0.0; // 综合转化率意图 [%] / Overall conversion intent [percent]
    _bFin     : BOOL := FALSE;// 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;// 组态域闸 [-] / Configuration domain gate
    _bMid     : BOOL := FALSE;// 中间量有限性闸 [-] / Intermediate finiteness gate
    _bOut     : BOOL := FALSE;// 出口有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_SCR_BED_LAST : INT := 2;        // 床层数组上界 [-] / Last bed index
    DL_SCR_KT       : LREAL := 0.020;  // 温度折算系数 [%/K] / Temperature gain [percent per K]
    DL_SCR_TREF     : LREAL := 450.0;  // 转化率基准温度 [degC] / Conversion reference temperature
    DL_SCR_TMAXREF  : LREAL := 400.0;  // 平衡限幅基准温度 [degC] / Ceiling reference temperature
    DL_SCR_APPROACH : LREAL := 8.750;  // 平衡温距折算损失 [%] / Approach loss [percent]
    DL_SCR_STOICH   : LREAL := 0.550;  // O2 与 SO2 化学计量比 [-] / Stoichiometric O2 to SO2 ratio
    DL_SCR_O2GAIN   : LREAL := 1.500;  // 缺氧惩罚增益 [%/1%] / Deficiency penalty gain
    DL_SCR_PENMAX   : LREAL := 15.0;   // 缺氧惩罚上限 [%] / Deficiency penalty ceiling
    DL_SCR_C_MIN    : LREAL := 0.0;    // 转化率量程下限 [%] / Conversion range floor
    DL_SCR_C_MAX    : LREAL := 100.0;  // 转化率量程上限 [%] / Conversion range ceiling
    DL_SCR_SO2_MAX  : LREAL := 20.0;   // SO2 入口浓度上限 [%] / Inlet SO2 ceiling
    DL_SCR_O2_MAX   : LREAL := 21.0;   // O2 入口浓度上限 [%] / Inlet O2 ceiling
END_VAR

(*--- 段 0｜出口预置安全值：不可信指标不得进 DCS 给定（R19） ---*)
fConvRate   := 0.0;   // 转化率安全值 [%] / Safe conversion value
fEquilLimit := 0.0;   // 限幅安全值 [%] / Safe ceiling value
bValid      := FALSE; // 可信标志预置 FALSE / Validity preset FALSE

(*--- 段 1｜入参非有限闸：NaN 自反 + Inf 差值自减双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fSo2In <> fSo2In) OR ((fSo2In - fSo2In) <> (fSo2In - fSo2In)) THEN _bFin := FALSE; END_IF
IF (fO2In <> fO2In) OR ((fO2In - fO2In) <> (fO2In - fO2In)) THEN _bFin := FALSE; END_IF

(*--- 段 2｜组态域闸：入口浓度必须落在 0 ~ 量程上限（量程错传时拒绝出值） ---*)
_bDom := TRUE;
IF (fSo2In < DL_SCR_C_MIN) OR (fSo2In > DL_SCR_SO2_MAX) THEN _bDom := FALSE; END_IF
IF (fO2In < DL_SCR_C_MIN) OR (fO2In > DL_SCR_O2_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 3｜意图计算一：最高床温与平衡限幅（全部算完再裁决，主体无 RETURN） ---*)
_fBedTmax := DL_SCR_TMAXREF;   // 初值取基准常量，避免以可能被污染的数组元素起算（R127）
FOR i := 0 TO DL_SCR_BED_LAST DO
    (* 元素级非有限双判：每个元素独立判定，循环上界与声明维度一致（0..2） *)
    IF (afBedTemp[i] <> afBedTemp[i]) OR ((afBedTemp[i] - afBedTemp[i]) <> (afBedTemp[i] - afBedTemp[i])) THEN
        _bFin := FALSE;
    END_IF
    IF afBedTemp[i] > _fBedTmax THEN
        _fBedTmax := afBedTemp[i];
    END_IF
END_FOR
_fEquil := DL_SCR_C_MAX - DL_SCR_KT * (_fBedTmax - DL_SCR_TMAXREF);
_fEquil := LIMIT(DL_SCR_C_MIN, _fEquil, DL_SCR_C_MAX);

(*--- 段 4｜意图计算二：三段潜力平均 ---*)
_fSum := 0.0;
FOR i := 0 TO DL_SCR_BED_LAST DO
    _fXi  := _fEquil - DL_SCR_KT * ABS(afBedTemp[i] - DL_SCR_TREF) - DL_SCR_APPROACH;
    _fSum := _fSum + _fXi;
END_FOR
_fAvg := _fSum / INT_TO_LREAL(DL_SCR_BED_LAST + 1);   // 除数为常量 3，结构上无零分母

(*--- 段 5｜意图计算三：缺氧惩罚（SO2 氧化需 0.55 倍摩尔氧） ---*)
_fNeedO2  := DL_SCR_STOICH * fSo2In;
_fPenalty := 0.0;
IF fO2In < _fNeedO2 THEN
    _fPenalty := LIMIT(DL_SCR_C_MIN, (_fNeedO2 - fO2In) * DL_SCR_O2GAIN, DL_SCR_PENMAX);
END_IF
_fConv := _fAvg - _fPenalty;
IF _fConv < DL_SCR_C_MIN THEN _fConv := DL_SCR_C_MIN; END_IF

(*--- 段 6｜中间量非有限闸：本拍累积量逐项双判（R19） ---*)
_bMid := TRUE;
IF (_fBedTmax <> _fBedTmax) OR ((_fBedTmax - _fBedTmax) <> (_fBedTmax - _fBedTmax)) THEN _bMid := FALSE; END_IF
IF (_fEquil <> _fEquil) OR ((_fEquil - _fEquil) <> (_fEquil - _fEquil)) THEN _bMid := FALSE; END_IF
IF (_fSum <> _fSum) OR ((_fSum - _fSum) <> (_fSum - _fSum)) THEN _bMid := FALSE; END_IF
IF (_fAvg <> _fAvg) OR ((_fAvg - _fAvg) <> (_fAvg - _fAvg)) THEN _bMid := FALSE; END_IF
IF (_fPenalty <> _fPenalty) OR ((_fPenalty - _fPenalty) <> (_fPenalty - _fPenalty)) THEN _bMid := FALSE; END_IF
IF (_fConv <> _fConv) OR ((_fConv - _fConv) <> (_fConv - _fConv)) THEN _bMid := FALSE; END_IF

(*--- 段 7｜出口量非有限闸：两个模拟出口逐项双判（R19） ---*)
_bOut := TRUE;
IF (_fConv <> _fConv) OR ((_fConv - _fConv) <> (_fConv - _fConv)) THEN _bOut := FALSE; END_IF
IF (_fEquil <> _fEquil) OR ((_fEquil - _fEquil) <> (_fEquil - _fEquil)) THEN _bOut := FALSE; END_IF

(*--- 段 8｜出口统一裁决：入参 ∪ 中间量 ∪ 出口三集合并集，唯一出口赋值段（R22/R23） ---*)
IF _bFin AND _bDom AND _bMid AND _bOut THEN
    fConvRate   := LIMIT(DL_SCR_C_MIN, _fConv, DL_SCR_C_MAX);       // 转化率限幅后下发
    fEquilLimit := LIMIT(DL_SCR_C_MIN, _fEquil, DL_SCR_C_MAX);      // 平衡限幅限幅后下发
    bValid      := TRUE;                                            // 本拍结果可信
    FC_DL_SulfuricConversionRateCalc := TRUE;                       // 返回值同步置 TRUE
ELSE
    fConvRate   := 0.0;   // 故障安全值：不给给定天花板 [%] / Fail-safe zero
    fEquilLimit := 0.0;   // 故障安全值：不给给定天花板 [%] / Fail-safe zero
    bValid      := FALSE; // 故障安全值：标志置 FALSE / Fail-safe FALSE
    FC_DL_SulfuricConversionRateCalc := FALSE;                      // 返回值同步置 FALSE
END_IF;
END_FUNCTION
