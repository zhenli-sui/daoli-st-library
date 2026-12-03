(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoalBlendMoistureCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 配煤加权水分计算（四组分）：
 *                         混合水分 [%] = Σ(配比_i × 水分_i) / Σ(配比_i)
 *                         配比可用质量流量或质量份额，量纲一致即可。
 * 量纲说明 (Units)      : 配比 [t/h 或 %]；水分 [wt%]；混合水分 [wt%]。
 * 典型算例 (Example)    : (w,m) = (50,10) (30,8) (20,12) (0,9)
 *                         → (500+240+240+0)/100 = 9.80 wt%
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 配比总和无效(≤0)
 *                         16#0001_0003 输入负值钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-B）
 *============================================================================*)
FUNCTION FC_DL_CoalBlendMoistureCalc : REAL
VAR_INPUT
    fW1Pct       : REAL;                // 组分 1 配比 [t/h 或 %] / Component 1 blending ratio
    fW2Pct       : REAL;                // 组分 2 配比 [t/h 或 %] / Component 2 blending ratio
    fW3Pct       : REAL;                // 组分 3 配比 [t/h 或 %] / Component 3 blending ratio
    fW4Pct       : REAL;                // 组分 4 配比 [t/h 或 %] / Component 4 blending ratio
    fM1Pct       : REAL;                // 组分 1 水分 [wt%] / Component 1 moisture [wt%]
    fM2Pct       : REAL;                // 组分 2 水分 [wt%] / Component 2 moisture [wt%]
    fM3Pct       : REAL;                // 组分 3 水分 [wt%] / Component 3 moisture [wt%]
    fM4Pct       : REAL;                // 组分 4 水分 [wt%] / Component 4 moisture [wt%]
END_VAR
VAR_OUTPUT
    fWSum        : REAL;                // 配比总和 [与输入同量纲] / Sum of blending ratios
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fW1Loc       : REAL;                // 组分 1 配比闸后局部值 / Gated local ratio 1
    fW2Loc       : REAL;                // 组分 2 配比闸后局部值 / Gated local ratio 2
    fW3Loc       : REAL;                // 组分 3 配比闸后局部值 / Gated local ratio 3
    fW4Loc       : REAL;                // 组分 4 配比闸后局部值 / Gated local ratio 4
    fM1Loc       : REAL;                // 组分 1 水分闸后局部值 [wt%] / Gated local moisture 1
    fM2Loc       : REAL;                // 组分 2 水分闸后局部值 [wt%] / Gated local moisture 2
    fM3Loc       : REAL;                // 组分 3 水分闸后局部值 [wt%] / Gated local moisture 3
    fM4Loc       : REAL;                // 组分 4 水分闸后局部值 [wt%] / Gated local moisture 4
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_CoalBlendMoistureCalc := 0.0;
bValid                      := FALSE;
uErrorId                    := 16#0000_0000;
fWSum                       := 0.0;
fW1Loc                      := 0.0;
fW2Loc                      := 0.0;
fW3Loc                      := 0.0;
fW4Loc                      := 0.0;
fM1Loc                      := 0.0;
fM2Loc                      := 0.0;
fM3Loc                      := 0.0;
fM4Loc                      := 0.0;

(* 段 2｜非有限闸（R19 入参集）：覆盖全部 8 个 REAL 入参 / Non-finite gate over all 8 REAL inputs *)
IF (fW1Pct = fW1Pct) AND ((fW1Pct - fW1Pct) = 0.0)
AND (fW2Pct = fW2Pct) AND ((fW2Pct - fW2Pct) = 0.0)
AND (fW3Pct = fW3Pct) AND ((fW3Pct - fW3Pct) = 0.0)
AND (fW4Pct = fW4Pct) AND ((fW4Pct - fW4Pct) = 0.0)
AND (fM1Pct = fM1Pct) AND ((fM1Pct - fM1Pct) = 0.0)
AND (fM2Pct = fM2Pct) AND ((fM2Pct - fM2Pct) = 0.0)
AND (fM3Pct = fM3Pct) AND ((fM3Pct - fM3Pct) = 0.0)
AND (fM4Pct = fM4Pct) AND ((fM4Pct - fM4Pct) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜输入负值收敛（判据与出口同源） / Negative input convergence *)
fW1Loc := fW1Pct;
fW2Loc := fW2Pct;
fW3Loc := fW3Pct;
fW4Loc := fW4Pct;
fM1Loc := fM1Pct;
fM2Loc := fM2Pct;
fM3Loc := fM3Pct;
fM4Loc := fM4Pct;
IF fW1Loc < 0.0 THEN
    fW1Loc := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fW2Loc < 0.0 THEN
    fW2Loc := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fW3Loc < 0.0 THEN
    fW3Loc := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fW4Loc < 0.0 THEN
    fW4Loc := 0.0;
    uErrorId := 16#0001_0003;
END_IF

(* 段 4｜配比总和域闸：分母侧，≤0 拒算（除零防护） / Ratio sum domain gate *)
fWSum := fW1Loc + fW2Loc + fW3Loc + fW4Loc;
IF fWSum <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 5｜加权水分计算 / Weighted moisture computation *)
FC_DL_CoalBlendMoistureCalc := ( fW1Loc * fM1Loc + fW2Loc * fM2Loc
                               + fW3Loc * fM3Loc + fW4Loc * fM4Loc ) / fWSum;

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_CoalBlendMoistureCalc <> FC_DL_CoalBlendMoistureCalc)
OR ((FC_DL_CoalBlendMoistureCalc - FC_DL_CoalBlendMoistureCalc) <> 0.0) THEN
    FC_DL_CoalBlendMoistureCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
