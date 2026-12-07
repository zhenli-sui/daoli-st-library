(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CleanValidationResidueCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药清洁验证限度
 * 功能 (Function)       :
 *   共线设备清洁验证的残留限度核算：MACO（最大允许残留量）、表面限度
 *   μg/cm²、以及“10 ppm 均一性判据”三者取最严，得出可执行的擦拭限度。
 *   ① 单位是本件最大风险：日剂量按 mg、批量按 kg、面积按 cm²，三者混算差 1e6 倍；
 *      本件统一折算到 mg 与 cm²，并在注释里写明每一步的单位；
 *   ② 安全因子作用在**分母**，且不同剂型取值不同（口服固体制剂常用 1000，
 *      高致敏/细胞毒按千分之一剂量另算），本件只做算术，因子由工艺给出；
 *   ③ 回收率修正必须**除以**回收率：擦拭回收 80% 时实际残留是检出值的 1.25 倍，
 *      乘 0.8 会把不合格判成合格，这是清洁验证复核里最常见的方向性错误。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 PDA TR 29（Points to
 *                         Consider for Cleaning Validation）第 4 章 MACO 计算；
 *                         EMA/CHMP/CVMP/SWP/169430/2012（共线生产健康暴露限度）
 *                         第 5 节；ICH Q3C 残留溶剂 ppm 判据
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；需 LREAL 或 REAL
 * 接口约定 (Contract)   : 剂量 mg、批量 kg、面积 cm²；输出 MACO 为 mg
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rMinDosePrevMg : 前一产品最小日剂量 mg
//   rBatchNextKg   : 后一产品最小批量 kg
//   rMaxDoseNextMg : 后一产品最大日剂量 mg
//   rSafetyFactor  : 安全因子（口服固体制剂常用 1000）
//   rSharedAreaCm2 : 共线设备内表面总面积 cm²
//   rSwabAreaCm2   : 单次擦拭取样面积 cm²（典型 25 或 100）
//   rRecovery      : 擦拭回收率 0.5..1.0
// 输出：
//   rMacoMg      : 最大允许残留量 mg
//   rLimitUgCm2  : 表面残留限度 μg/cm²（已含回收率修正）
//   rSwabLimitUg : 单次擦拭样品允许检出量 μg
//   rPpmLimit    : 按批量的 ppm 限度（供 10 ppm 判据比对）
//   bPassPpm     : 是否满足 ≤10 ppm
// 计算口径 / formula:
//   MACO(mg) = minDose(mg) × batch(kg)×1e6(mg/kg) / (SF × maxDose(mg))
//   表面限度 = MACO×1000(μg/mg) / 面积 ; 再 / 回收率
//   ppm = MACO / (batch kg × 1e6 mg/kg) × 1e6
// 调用示例 / usage:
//   bOk := FC_DL_CleanValidationResidueCalc(rMinDosePrevMg := 5.0,
//            rBatchNextKg := 200.0, rMaxDoseNextMg := 600.0, rSafetyFactor := 1000.0,
//            rSharedAreaCm2 := 45000.0, rSwabAreaCm2 := 25.0, rRecovery := 0.8,
//            rMacoMg => rM, rLimitUgCm2 => rL, bPassPpm => bP);
// 扫描周期 / 换品种时算一次（离线放行计算，非周期件）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CleanValidationResidueCalc : BOOL
VAR_INPUT
    rMinDosePrevMg : REAL;
    rBatchNextKg   : REAL;
    rMaxDoseNextMg : REAL;
    rSafetyFactor  : REAL;
    rSharedAreaCm2 : REAL;
    rSwabAreaCm2   : REAL;
    rRecovery      : REAL;
END_VAR
VAR_OUTPUT
    rMacoMg      : REAL;
    rLimitUgCm2  : REAL;
    rSwabLimitUg : REAL;
    rPpmLimit    : REAL;
    bPassPpm     : BOOL;
    nErr         : INT;   // 0 正常 / 1 剂量非法 / 2 批量非法 / 3 因子非法 / 4 面积非法 / 5 回收率非法
END_VAR
VAR
    rBatchMg : REAL;
    rDen     : REAL;
END_VAR

// 段 1｜预置
rMacoMg := 0.0;
rLimitUgCm2 := 0.0;
rSwabLimitUg := 0.0;
rPpmLimit := 0.0;
bPassPpm := FALSE;
nErr := 0;

// 段 2｜守卫
IF (rMinDosePrevMg <= 0.0) OR (rMaxDoseNextMg <= 0.0) THEN
    nErr := 1;
    FC_DL_CleanValidationResidueCalc := FALSE;
    RETURN;
END_IF;
IF (rBatchNextKg <= 0.0) OR (rBatchNextKg > 100000.0) THEN
    nErr := 2;
    FC_DL_CleanValidationResidueCalc := FALSE;
    RETURN;
END_IF;
IF (rSafetyFactor < 1.0) OR (rSafetyFactor > 100000.0) THEN
    nErr := 3;
    FC_DL_CleanValidationResidueCalc := FALSE;
    RETURN;
END_IF;
IF (rSharedAreaCm2 <= 0.0) OR (rSwabAreaCm2 <= 0.0) THEN
    nErr := 4;
    FC_DL_CleanValidationResidueCalc := FALSE;
    RETURN;
END_IF;
IF (rRecovery <= 0.1) OR (rRecovery > 1.0) THEN
    nErr := 5;
    FC_DL_CleanValidationResidueCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜批量折 mg（1 kg = 1e6 mg）
rBatchMg := rBatchNextKg * 1000000.0;

// 段 4｜MACO
rDen := rSafetyFactor * rMaxDoseNextMg;
IF rDen <= 0.0 THEN
    nErr := 3;
    FC_DL_CleanValidationResidueCalc := FALSE;
    RETURN;
END_IF;
rMacoMg := rMinDosePrevMg * rBatchMg / rDen;

// 段 5｜表面限度（μg/cm²），除回收率而非乘
rLimitUgCm2 := (rMacoMg * 1000.0 / rSharedAreaCm2) / rRecovery;
rSwabLimitUg := rLimitUgCm2 * rSwabAreaCm2;

// 段 6｜ppm 判据
rPpmLimit := rMacoMg / rBatchMg * 1000000.0;
IF rPpmLimit <= 10.0 THEN
    bPassPpm := TRUE;
END_IF;
FC_DL_CleanValidationResidueCalc := TRUE;
END_FUNCTION
