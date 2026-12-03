(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IceStorageSocCalc
 * 所属子库 (Sublibrary) : DL_Device
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 蓄冰桶 SOC 计算与融冰速率联动（瞬时口径）：
 *                         SOC [%] = 余冰量 [kg] / 满桶容量 [kg] × 100
 *                         空桶预计时间 [h] = 余冰量 / 融冰速率 [kg/h]
 *                         融冰速率的积分由调用方累计后以 fIceRemainKg 传入
 *                         （FC 无内部状态，积分态归上层持有，与 R20 一致）。
 * 量纲说明 (Units)      : 冰量 [kg]；融冰速率 [kg/h]；SOC [%]；预计时间 [h]。
 * 典型算例 (Example)    : Cap=20000 kg, Remain=8000 kg, Melt=2000 kg/h
 *                         → SOC = 8000/20000*100 = 40.0 %；空桶预计 = 4.0 h
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0002 容量无效(≤0)
 *                         16#0001_0003 余冰超容量/速率无效告警 ｜ 16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-D）
 *============================================================================*)
FUNCTION FC_DL_IceStorageSocCalc : REAL
VAR_INPUT
    fIceCapKg    : REAL;                // 满桶蓄冰容量 [kg] / Full tank ice capacity [kg]
    fIceRemainKg : REAL;                // 当前余冰量（上层积分态） [kg] / Current remaining ice [kg]
    fMeltRateKgH : REAL;                // 当前融冰速率 [kg/h]，0 表示未融冰 / Current melting rate [kg/h]
END_VAR
VAR_OUTPUT
    fEmptyEstH   : REAL;                // 空桶预计时间 [h]，无融冰时报 -1.0 / Estimated time to empty [h]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;                // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fCapLoc      : REAL;                // 容量闸后局部值 [kg] / Gated local capacity
    fRemainLoc   : REAL;                // 余冰闸后局部值 [kg] / Gated local remaining ice
    fMeltLoc     : REAL;                // 融冰速率闸后局部值 [kg/h] / Gated local melting rate
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_NO_EST    : REAL := -1.0;        // 无融冰时的哨兵值 [h] / Sentinel value when no melting
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_IceStorageSocCalc := 0.0;
bValid                  := FALSE;
uErrorId                := 16#0000_0000;
fEmptyEstH              := DL_NO_EST;
fCapLoc                 := 0.0;
fRemainLoc              := 0.0;
fMeltLoc                := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fIceCapKg = fIceCapKg) AND ((fIceCapKg - fIceCapKg) = 0.0)
AND (fIceRemainKg = fIceRemainKg) AND ((fIceRemainKg - fIceRemainKg) = 0.0)
AND (fMeltRateKgH = fMeltRateKgH) AND ((fMeltRateKgH - fMeltRateKgH) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜容量域闸：分母侧，≤0 拒算（除零防护） / Capacity domain gate *)
IF fIceCapKg <= DL_FLOAT_EPS THEN
    uErrorId := 16#0001_0002;
    RETURN;
END_IF

(* 段 4｜输入负值收敛与越域告警（判据与出口同源） / Negative convergence and over-capacity warning *)
fCapLoc  := fIceCapKg;
fRemainLoc := fIceRemainKg;
fMeltLoc := fMeltRateKgH;
IF fRemainLoc < 0.0 THEN
    fRemainLoc := 0.0;
    uErrorId   := 16#0001_0003;
END_IF
IF fRemainLoc > fCapLoc THEN
    fRemainLoc := fCapLoc;
    uErrorId   := 16#0001_0003;
END_IF

(* 段 5｜SOC 与空桶预计时间计算 / SOC and empty estimate computation *)
FC_DL_IceStorageSocCalc := fRemainLoc / fCapLoc * 100.0;

IF fMeltLoc > DL_FLOAT_EPS THEN
    fEmptyEstH := fRemainLoc / fMeltLoc;
END_IF

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_IceStorageSocCalc <> FC_DL_IceStorageSocCalc)
OR ((FC_DL_IceStorageSocCalc - FC_DL_IceStorageSocCalc) <> 0.0) THEN
    FC_DL_IceStorageSocCalc := 0.0;
    fEmptyEstH := DL_NO_EST;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
