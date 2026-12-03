(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IceHarvestTimeCalc
 * 所属子库 (Sublibrary) : DL_Device
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖 Standard.library（ABS/LIMIT），全 REAL 运算
 * 功能描述 (Function)   : 脱冰热气时间估算（冰厚联动线性模型）：
 *                         t [s] = 基准时间 [s] + kThk × 冰厚 [mm]
 *                         冰越厚热气融脱时间越长；结果下限 10 s（机械阀动作
 *                         与水幕建立的最短物理时间，防零窗抖动）。
 * 量纲说明 (Units)      : 冰厚 [mm]（1 µm = 0.001 mm，上游若给 µm 请先换算）；
 *                         时间 [s]；系数 [s/mm]。
 * 典型算例 (Example)    : Thk=2.0 mm, Base=90 s, k=30 s/mm → 90 + 60 = 150 s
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
FUNCTION FC_DL_IceHarvestTimeCalc : REAL
VAR_INPUT
    fIceThkMm    : REAL;                // 结冰厚度 [mm]，典型 1.5~3.0 / Ice sheet thickness [mm]
    fBaseSec     : REAL := 90.0;        // 基准热气时间 [s]（1.5 mm 冰标定）/ Base hot gas time [s]
    fKThk        : REAL := 30.0;        // 冰厚联动系数 [s/mm] / Thickness coupling coefficient [s/mm]
END_VAR
VAR_OUTPUT
    fThkTermSec  : REAL;                // 冰厚联动项 [s] / Thickness coupling term [s]
    bValid       : BOOL;                // 本拍输出有效 / Output valid this cycle
    uErrorId     : UDINT;                // 故障码，0 = 无故障 / Error code, 0 = no error
END_VAR
VAR
    fThkLoc      : REAL;                // 冰厚闸后局部值 [mm] / Gated local thickness
    fBaseLoc     : REAL;                // 基准时间闸后局部值 [s] / Gated local base time
    fKLoc        : REAL;                // 系数闸后局部值 [s/mm] / Gated local coefficient
END_VAR
VAR CONSTANT
    DL_FLOAT_EPS : REAL := 1.0E-6;      // 浮点判零容差 / Float zero tolerance
    DL_T_MIN     : REAL := 10.0;        // 时间下限 [s] / Minimum harvest time [s]
    DL_THK_MAX   : REAL := 10.0;        // 冰厚合理上限 [mm] / Reasonable upper bound of thickness [mm]
END_VAR

(* 段 1｜安全预置 / Safe preset *)
FC_DL_IceHarvestTimeCalc := 0.0;
bValid                   := FALSE;
uErrorId                 := 16#0000_0000;
fThkTermSec              := 0.0;
fThkLoc                  := 0.0;
fBaseLoc                 := 0.0;
fKLoc                    := 0.0;

(* 段 2｜非有限闸（R19 入参集） / Non-finite gate over all REAL inputs *)
IF (fIceThkMm = fIceThkMm) AND ((fIceThkMm - fIceThkMm) = 0.0)
AND (fBaseSec = fBaseSec) AND ((fBaseSec - fBaseSec) = 0.0)
AND (fKThk = fKThk) AND ((fKThk - fKThk) = 0.0) THEN
    (* 通过后继续 *)
ELSE
    uErrorId := 16#0001_0001;
    RETURN;
END_IF

(* 段 3｜输入越域收敛（判据与出口同源） / Input range convergence *)
fThkLoc  := LIMIT(0.0, fIceThkMm, DL_THK_MAX);
fBaseLoc := ABS(fBaseSec);
fKLoc    := ABS(fKThk);
IF (fIceThkMm < 0.0) OR (fIceThkMm > DL_THK_MAX) THEN
    uErrorId := 16#0001_0003;
END_IF
IF (fBaseSec < 0.0) OR (fKThk < 0.0) THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 4｜时间估算与下限收敛 / Time estimation and lower bound convergence *)
fThkTermSec := fKLoc * fThkLoc;
FC_DL_IceHarvestTimeCalc := LIMIT(DL_T_MIN, fBaseLoc + fThkTermSec, fBaseLoc + fThkTermSec);
IF FC_DL_IceHarvestTimeCalc = DL_T_MIN THEN
    uErrorId := 16#0001_0003;
END_IF

(* 段 5｜出口非有限闸（R19 出口集） / Exit non-finite gate *)
IF (FC_DL_IceHarvestTimeCalc <> FC_DL_IceHarvestTimeCalc)
OR ((FC_DL_IceHarvestTimeCalc - FC_DL_IceHarvestTimeCalc) <> 0.0) THEN
    FC_DL_IceHarvestTimeCalc := DL_T_MIN;
    uErrorId := 16#0001_0004;
    RETURN;
END_IF

bValid := TRUE;
END_FUNCTION
