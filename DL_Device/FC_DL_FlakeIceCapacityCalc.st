(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlakeIceCapacityCalc
 * 所属子库 (Sublibrary) : DL_Device
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 片冰机制冰能力折算（环境/水温双修正）：
 *                         cap [t/d] = 名义能力 × (1 - kAmb × (环温 - 32))
 *                                   × (1 - kWater × (水温 - 15))
 *                         名义能力按 环温 32 °C / 水温 15 °C 标定，高温工况衰减。
 *                         双因子钳位 [0.3, 1.5]，最终能力钳位 [0, 名义]。
 * 量纲说明 (Units)      : 能力 [t/d]；温度 [°C]；系数 [1/°C]。
 * 典型算例 (Example)    : Nom=10 t/d, Amb=40, Water=20
 *                         → (1 - 0.015*8) = 0.88；(1 - 0.02*5) = 0.90
 *                         → 10*0.88*0.90 = 7.92 t/d
 * 溯源     (Origin)     : clean-room 自研
 * 依赖     (Depends)    : 无 DL_ 内部依赖
 * 错误码   (ErrorId)    : 16#0001_0001 非有限输入 ｜ 16#0001_0003 输入越域钳位
 *                         16#0001_0004 结果非有限兜底
 * 红线自检 (Redline)    : R1 ✓ 零全局 ｜ R2 ✓ 零物理地址 ｜ R3 ✓ 纯 IEC 61131-3
 *                         R4 ✓ 除零/越界/浮点容差 ｜ R5 ✓ 全变量双语注释
 *                         R6 N/A（无状态机）｜ R7 N/A（无实例调用）
 *                         R19 ✓ 非有限闸覆盖入参∪中间量∪出口，故障出口写安全值
 * 修订历史 (Revision)   :
 *   2026-11-30  v1.0.0  首版入库（R99 补差冲刺批次 R99-D）
 *============================================================================*)
FUNCTION FC_DL_FlakeIceCapacityCalc : REAL
VAR_INPUT
    fNomCapTd    : REAL;                // 名义制冰能力 [t/d]（标定工况）/ Nominal ice capacity [t/d]
    fAmbTC       : REAL;                // 环境温度 [°C] / Ambient temperature [degC]
    fWaterTC     : REAL;                // 制冰水温 [°C] / Ice-making water temperature [degC]
    fKAmb        : REAL := 0.015;       // 环温衰减系数 [1/°C] / Ambient derating coefficient [1/degC]
    fKWater      : REAL := 0.02;        // 水温衰减系数 [1/°C] / Water temperature derating coefficient [1/degC]
END_VAR
VAR_OUTPUT
    fAmbFac      : REAL;                // 环温修正因子 [-] / Ambient correction factor
    fWaterFac    : REAL;                // 水温修正因子 [-] / Water correction factor
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;               // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fNomLoc      : REAL;                // 名义能力闸后局部值 [t/d] / Gated local nominal capacity
    fAmbLoc      : REAL;                // 环温闸后局部值 [°C] / Gated local ambient temperature
    fWaterLoc    : REAL;                // 水温闸后局部值 [°C] / Gated local water temperature
    fKAmbLoc     : REAL;                // 环温系数闸后局部值 [1/°C] / Gated local ambient coefficient
    fKWaterLoc   : REAL;                // 水温系数闸后局部值 [1/°C] / Gated local water coefficient
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_FAC_MIN   : REAL := 0.3;         // 修正因子下限 [-] / Correction factor lower bound
    DL_FAC_MAX   : REAL := 1.5;         // 修正因子上限 [-] / Correction factor upper bound
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_FlakeIceCapacityCalc := 0.0;
bValid                     := FALSE;
uErrorId                   := 16#0000_0000;
fAmbFac                    := 1.0;
fWaterFac                  := 1.0;
fNomLoc                    := 0.0;
fAmbLoc                    := 0.0;
fWaterLoc                  := 0.0;
fKAmbLoc                   := 0.0;
fKWaterLoc                 := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fNomCapTd = fNomCapTd) AND ((fNomCapTd - fNomCapTd) = 0.0)
AND (fAmbTC = fAmbTC) AND ((fAmbTC - fAmbTC) = 0.0)
AND (fWaterTC = fWaterTC) AND ((fWaterTC - fWaterTC) = 0.0)
AND (fKAmb = fKAmb) AND ((fKAmb - fKAmb) = 0.0)
AND (fKWater = fKWater) AND ((fKWater - fKWater) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜输入越域收敛（判据与出口同源） / Input range convergence *)
fNomLoc    := fNomCapTd;
fAmbLoc    := fAmbTC;
fWaterLoc  := fWaterTC;
fKAmbLoc   := ABS(fKAmb);
fKWaterLoc := ABS(fKWater);
IF fNomLoc < 0.0 THEN
    fNomLoc  := 0.0;
    uErrorId := 16#0001_0003;
END_IF
IF (fKAmb < 0.0) OR (fKWater < 0.0) THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 4｜双修正因子计算并钳位 / Dual correction factors with clamping *)
fAmbFac   := LIMIT(DL_FAC_MIN, 1.0 - fKAmbLoc * (fAmbLoc - 32.0), DL_FAC_MAX);
fWaterFac := LIMIT(DL_FAC_MIN, 1.0 - fKWaterLoc * (fWaterLoc - 15.0), DL_FAC_MAX);
IF (fAmbFac = DL_FAC_MIN) OR (fAmbFac = DL_FAC_MAX)
OR (fWaterFac = DL_FAC_MIN) OR (fWaterFac = DL_FAC_MAX) THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜能力合成与最终收敛 / Capacity composition and final convergence *)
FC_DL_FlakeIceCapacityCalc := LIMIT(0.0, fNomLoc * fAmbFac * fWaterFac, fNomLoc);

(* 段 6｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_FlakeIceCapacityCalc <> FC_DL_FlakeIceCapacityCalc)
OR ((FC_DL_FlakeIceCapacityCalc - FC_DL_FlakeIceCapacityCalc) <> 0.0) THEN
    FC_DL_FlakeIceCapacityCalc := 0.0;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
