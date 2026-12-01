(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeodorizerSteamCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 脱臭汽提蒸汽耗量计算：
 *                         蒸汽总耗 [kg/h] = 油量 [t/h] × 单耗 [kg/t 油]
 *                         单耗 [kg/t 油] = 基准汽耗 [kg/t] + kFfa × FFA [%]
 *                         FFA 越高汽提负担越重，按 fKFfa 线性追加。
 * 量纲说明 (Units)      : 油量 [t/h]；汽耗 [kg/t]；FFA [wt%]；蒸汽总耗 [kg/h]。
 * 典型算例 (Example)    : Oil=10 t/h, FFA=0.5 %, 基准 15 kg/t, kFfa=5
 *                         → 单耗 = 15 + 5*0.5 = 17.5 kg/t → 总耗 = 10*17.5 = 175 kg/h
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0003 输入越域钳位
 *                         16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-C）
 *============================================================================*)
FUNCTION FC_DL_DeodorizerSteamCalc : REAL
VAR_INPUT
    fOilTh         : REAL;              // 脱臭油处理量 [t/h] / Deodorizer oil throughput [t/h]
    fFfaInPct      : REAL;              // 进料 FFA 含量 [wt%] / Feed FFA content [wt%]
    fSteamBaseKgPT : REAL := 15.0;      // 基准汽耗 [kg/t 油] / Base steam consumption [kg per t oil]
    fKFfa          : REAL := 5.0;       // FFA 联动汽耗 [kg/t 油 per %FFA] / FFA coupled steam [kg per t oil per pct FFA]
END_VAR
VAR_OUTPUT
    fSteamKgPT     : REAL;              // 折算单耗 [kg/t 油] / Specific steam consumption [kg per t oil]
    bValid         : BOOL;              // 本拍输出有效 / Output valid this cycle
    uErrorId       : UDINT;             // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fOilLoc        : REAL;              // 油量闸后局部值 [t/h] / Gated local oil throughput
    fFfaLoc        : REAL;              // FFA 闸后局部值 [wt%] / Gated local FFA
    fBaseLoc       : REAL;              // 基准汽耗闸后局部值 [kg/t] / Gated local base consumption
    fKLoc          : REAL;              // 系数闸后局部值 / Gated local coefficient
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS   : REAL := 1.0E-6;    // 浮点判零容差 / Float zero tolerance
    DL_SPEC_MAX    : REAL := 100.0;     // 单耗合理上限 [kg/t] / Reasonable upper bound of specific consumption
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_DeodorizerSteamCalc := 0.0;
bValid                    := FALSE;
uErrorId                  := 16#0000_0000;
fSteamKgPT                := 0.0;
fOilLoc                   := 0.0;
fFfaLoc                   := 0.0;
fBaseLoc                  := 0.0;
fKLoc                     := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fOilTh = fOilTh) AND ((fOilTh - fOilTh) = 0.0)
AND (fFfaInPct = fFfaInPct) AND ((fFfaInPct - fFfaInPct) = 0.0)
AND (fSteamBaseKgPT = fSteamBaseKgPT) AND ((fSteamBaseKgPT - fSteamBaseKgPT) = 0.0)
AND (fKFfa = fKFfa) AND ((fKFfa - fKFfa) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜输入负值收敛（判据与出口同源） / Negative input convergence *)
fOilLoc  := fOilTh;
fFfaLoc  := fFfaInPct;
fBaseLoc := ABS(fSteamBaseKgPT);
fKLoc    := ABS(fKFfa);
IF fOilLoc < 0.0 THEN
    fOilLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF fFfaLoc < 0.0 THEN
    fFfaLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF (fSteamBaseKgPT < 0.0) OR (fKFfa < 0.0) THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 4｜单耗与总耗计算 / Specific and total consumption computation *)
fSteamKgPT := fBaseLoc + fKLoc * fFfaLoc;
IF fSteamKgPT > DL_SPEC_MAX THEN
    fSteamKgPT := DL_SPEC_MAX;
    uErrorId   := 16#0001_0003;
END_IF

FC_DL_DeodorizerSteamCalc := fOilLoc * fSteamKgPT;

(* 段 5｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_DeodorizerSteamCalc <> FC_DL_DeodorizerSteamCalc)
OR ((FC_DL_DeodorizerSteamCalc - FC_DL_DeodorizerSteamCalc) <> 0.0) THEN
    FC_DL_DeodorizerSteamCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
