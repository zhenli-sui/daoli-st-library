(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CokeReactivityCriCalc
 * 所属子库 (Sublibrary) : DL_Process
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 焦炭反应性 CRI 指数计算（CO2 反应性，国标法）：
 *                         CRI [%] = (反应前焦样质量 - 反应后焦样质量)
 *                                   / 反应前焦样质量 × 100
 *                         与 CSR（反应后强度）配套使用，CRI 越低热强度越好。
 * 量纲说明 (Units)      : 质量 [g]（标准法 200 g 焦样）；CRI [%]。
 * 典型算例 (Example)    : m0=200.0 g, m1=160.0 g → (200-160)/200*100 = 20.0 %
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 焦样质量无效(≤0)
 *                         16#0001_0003 反应后>反应前倒挂钳位 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-B）
 *============================================================================*)
FUNCTION FC_DL_CokeReactivityCriCalc : REAL
VAR_INPUT
    fMassInitG   : REAL;                // 反应前焦样质量 [g] / Coke sample mass before reaction [g]
    fMassAfterG  : REAL;                // 反应后焦样质量 [g] / Coke sample mass after reaction [g]
END_VAR
VAR_OUTPUT
    fMassLossG   : REAL;                // 反应失重 [g] / Reaction mass loss [g]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fMass0Loc    : REAL;                // 反应前质量闸后局部值 [g] / Gated local initial mass
    fMass1Loc    : REAL;                // 反应后质量闸后局部值 [g] / Gated local after mass
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_CokeReactivityCriCalc := 0.0;
bValid                      := FALSE;
uErrorId                    := 16#0000_0000;
fMassLossG                  := 0.0;
fMass0Loc                   := 0.0;
fMass1Loc                   := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fMassInitG = fMassInitG) AND ((fMassInitG - fMassInitG) = 0.0)
AND (fMassAfterG = fMassAfterG) AND ((fMassAfterG - fMassAfterG) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜焦样质量域闸：分母侧，≤0 拒算（除零防护） / Sample mass domain gate *)
IF fMassInitG <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜失重计算（判据与出口同源） / Mass loss computation *)
fMass0Loc  := fMassInitG;
fMass1Loc  := fMassAfterG;
fMassLossG := fMass0Loc - fMass1Loc;

(* 段 5｜倒挂收敛：反应后 > 反应前 判称量倒挂，CRI 归 0 告警 / Inverted weighing convergence *)
IF fMassLossG < 0.0 THEN
    fMassLossG := 0.0;
    uErrorId   := 16#0001_0003;
END_IF

FC_DL_CokeReactivityCriCalc := fMassLossG / fMass0Loc * 100.0;

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_CokeReactivityCriCalc <> FC_DL_CokeReactivityCriCalc)
OR ((FC_DL_CokeReactivityCriCalc - FC_DL_CokeReactivityCriCalc) <> 0.0) THEN
    FC_DL_CokeReactivityCriCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
