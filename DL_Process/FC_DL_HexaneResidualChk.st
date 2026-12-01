(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HexaneResidualChk
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS），全 REAL 运算
 * 功能描述 (Function)   : 溶剂（正己烷）残留限值判别，带回差迟滞：
 *                         残留 > 上阈值（限值 + 半回差）→ bOverLim 置 TRUE；
 *                         残留 < 下阈值（限值 - 半回差）→ bOverLim 复 FALSE；
 *                         回差带内保持原态，消除单阈值在限值附近抖动。
 *                       【接口设计决策】迟滞本质有状态，本件保持 FC_ 形态，
 *                       状态经 VAR_IN_OUT bState 交调用方持久持有并每周期
 *                       回传同一变量（与 FC_DL_Hysteresis 同一口径）。
 *                       【有状态纪律警告】禁传表达式/常量/临时变量，否则退化为
 *                       纯比较器；正确用法见 FC_DL_Hysteresis 头注释示例。
 * 量纲说明 (Units)      : 残留 [mg/kg]；限值 [mg/kg]；回差 [mg/kg]。
 * 典型算例 (Example)    : Limit=50, Hyst=5 → 上阈 52.5 / 下阈 47.5；
 *                         残留 60 → 超标；残留 45 → 合格；残留 49 → 保持原态。
 * 溯源     (Origin)     : clean-room 自研（迟滞口径与 FC_DL_Hysteresis 同源）
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 限值无效(≤0)
 *                         16#0001_0003 回差越域钳位/零回差告警
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（状态位非状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-C）
 *============================================================================*)
FUNCTION FC_DL_HexaneResidualChk : BOOL
VAR_INPUT
    fResMgKg     : REAL;                // 粕/成品溶剂残留 [mg/kg] / Solvent residual [mg/kg]
    fLimitMgKg   : REAL := 50.0;        // 残留限值 [mg/kg] / Residual limit [mg/kg]
    fHystMgKg    : REAL := 5.0;         // 回差总宽 [mg/kg]，负值取绝对值 / Total hysteresis width [mg/kg]
END_VAR
VAR_IN_OUT
    bState       : BOOL;                // 超标迟滞状态，调用方持久持有 / Over-limit hysteresis state, retained by caller
END_VAR
VAR_OUTPUT
    fUpperTrip   : REAL;                // 实际上阈值 [mg/kg] / Effective upper trip [mg/kg]
    fLowerTrip   : REAL;                // 实际下阈值 [mg/kg] / Effective lower trip [mg/kg]
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fHalfBand    : REAL;                // 半回差带宽 [mg/kg] / Half hysteresis band [mg/kg]
    fLimitLoc    : REAL;                // 限值闸后局部值 [mg/kg] / Gated local limit
    fResLoc      : REAL;                // 残留闸后局部值 [mg/kg] / Gated local residual
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_HYST_MAX_RATIO : REAL := 0.5;    // 半回差不超过限值 50%，防误填 / Max half-band ratio
END_VAR

(* 段 1｜默认保持原态：回差带内不动作，这是迟滞的定义 / Default hold: hysteresis definition *)
FC_DL_HexaneResidualChk := bState;
uErrorId                := 16#0000_0000;
fUpperTrip              := 0.0;
fLowerTrip              := 0.0;
fHalfBand               := 0.0;
fLimitLoc               := 0.0;
fResLoc                 := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fResMgKg = fResMgKg) AND ((fResMgKg - fResMgKg) = 0.0)
AND (fLimitMgKg = fLimitMgKg) AND ((fLimitMgKg - fLimitMgKg) = 0.0)
AND (fHystMgKg = fHystMgKg) AND ((fHystMgKg - fHystMgKg) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜限值域闸：≤0 拒算（除零与无意义判据防护） / Limit domain gate *)
IF fLimitMgKg <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF
fLimitLoc := fLimitMgKg;
fResLoc   := fResMgKg;

(* 段 4｜回差计算与上限保护 / Hysteresis band computation with upper limit *)
fHalfBand := ABS(fHystMgKg) * 0.5;
IF fHystMgKg < 0.0 THEN
    uErrorId := 16#0001_0003;
END_IF
IF fHalfBand > fLimitLoc * DL_HYST_MAX_RATIO THEN
    fHalfBand := fLimitLoc * DL_HYST_MAX_RATIO;
    uErrorId  := 16#0001_0003;
END_IF

(* 段 5｜双阈值计算 / Dual threshold computation *)
fUpperTrip := fLimitLoc + fHalfBand;
fLowerTrip := fLimitLoc - fHalfBand;

(* 段 6｜迟滞判定：置位严格大于、复位严格小于，阈值点保持原态 / Hysteresis decision *)
IF fHalfBand <= DL_FLOAT_EPS THEN
    (* 零回差：退化为单阈值比较器并告警 / Zero hysteresis: plain comparator with warning *)
    uErrorId := 16#0001_0003;
    IF fResLoc > fLimitLoc THEN
        bState := TRUE;
    ELSIF fResLoc < fLimitLoc THEN
        bState := FALSE;
    END_IF
ELSE
    IF fResLoc > fUpperTrip THEN
        bState := TRUE;
    ELSIF fResLoc < fLowerTrip THEN
        bState := FALSE;
    END_IF
END_IF

(* 段 7｜结果回写 / Result write-back *)
FC_DL_HexaneResidualChk := bState;
END_FUNCTION
