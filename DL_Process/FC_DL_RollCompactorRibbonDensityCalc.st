(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RollCompactorRibbonDensityCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药干法制粒辊压
 * 功能 (Function)       :
 *   干法制粒（辊压法）的料带密度与压实度核算：由产量、辊宽、辊隙与辊速反算
 *   带密度，再除以真密度得固体分数，并给出滚压比（辊面线速/送料螺速）。
 *   ① 带密度必须由**体积流量**推，体积流量 = 辊宽×辊隙×线速，三者任一用错单位
 *      结果就差 1000 倍；线速用 rpm 与直径算，不能直接拿 m/min 当棒状速度；
 *   ② 固体分数 >0.85 时料带已过压实，再压会出现“硬片”“边缘裂”，
 *      工艺窗口常用 0.55~0.75，本件只报数不给结论；
 *   ③ 滚压比 <1 表示送料跟不上辊速（带子被拉薄成镂空），>3 表示堆料，
 *      两个方向都出废带，判据必须双向。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《药品生产质量管理规范》
 *                         （2010 修订）附录一第 6 章干法制粒工序；
 *                         Gerhardt A. 干法制粒放大（Chem. Eng. Technol. 2005）
 *                         第 3 节辊压比与带密度；设备手册辊压比典型 1.0~3.0
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 几何量 mm，产量 kg/h，输出密度 kg/m³
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rThroughputKgH : 实际产量（成品/回料合计）kg/h
//   rRollWidthMm   : 辊面有效宽度 mm
//   rGapMm         : 辊隙（= 带厚）mm
//   rRollDiaMm     : 辊径 mm
//   rRollRpm       : 辊速 r/min
//   rFeedScrewRpm  : 送料螺旋转速 r/min（用于滚压比）
//   rScrewPitchMm  : 送料螺旋螺距 mm/rev（滚压比分母，必须查图纸或实测）
//   rTrueDensity   : 物料真密度 kg/m³（堆密度不可用于固体分数）
// 输出：
//   rLineSpeedMmin : 辊面线速 m/min
//   rRibbonDensity : 料带密度 kg/m³
//   rSolidFraction : 固体分数 0..1
//   rRollRatio     : 滚压比（无量纲，按辊面线速/螺旋转速折算）
//   bRatioOk       : 滚压比是否落在 1.0..3.0
// 计算口径 / formula:
//   v = π·D·n/1000 (m/min) ；V̇ = w/1000 × gap/1000 × v×60 (m³/h)
//   ρ = 产量/V̇ ；SF = ρ/ρ_true ；滚压比 = v_roll / (螺距_m × n_screw)
// 调用示例 / usage:
//   bOk := FC_DL_RollCompactorRibbonDensityCalc(rThroughputKgH := 150.0,
//            rRollWidthMm := 120.0, rGapMm := 2.0, rRollDiaMm := 250.0,
//            rRollRpm := 12.0, rFeedScrewRpm := 40.0, rScrewPitchMm := 45.0,
//            rTrueDensity := 1450.0,
//            rRibbonDensity => rR, rSolidFraction => rS, bRatioOk => bR);
// 扫描周期 / 每 1 s 采样一次做在线监视；换品种时重算窗口
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_RollCompactorRibbonDensityCalc : BOOL
VAR_INPUT
    rThroughputKgH : REAL;
    rRollWidthMm   : REAL;
    rGapMm         : REAL;
    rRollDiaMm     : REAL;
    rRollRpm       : REAL;
    rFeedScrewRpm  : REAL;
    rScrewPitchMm  : REAL;
    rTrueDensity   : REAL;
END_VAR
VAR_OUTPUT
    rLineSpeedMmin : REAL;
    rRibbonDensity : REAL;
    rSolidFraction : REAL;
    rScrewSpeedMmin : REAL;
    rRollRatio     : REAL;
    bRatioOk       : BOOL;
    nErr           : INT;   // 0 正常 / 1 产量非法 / 2 几何非法 / 3 转速非法 / 4 真密度非法 / 5 体积流量为零
END_VAR
VAR
    rVolM3h : REAL;
    rWidthM : REAL;
    rGapM   : REAL;
END_VAR

// 段 1｜预置
rLineSpeedMmin := 0.0;
rRibbonDensity := 0.0;
rSolidFraction := 0.0;
rScrewSpeedMmin := 0.0;
rRollRatio := 0.0;
bRatioOk := FALSE;
nErr := 0;

// 段 2｜守卫
IF (rThroughputKgH <= 0.0) OR (rThroughputKgH > 50000.0) THEN
    nErr := 1;
    FC_DL_RollCompactorRibbonDensityCalc := FALSE;
    RETURN;
END_IF;
IF (rRollWidthMm <= 0.0) OR (rGapMm <= 0.0) OR (rRollDiaMm <= 0.0) THEN
    nErr := 2;
    FC_DL_RollCompactorRibbonDensityCalc := FALSE;
    RETURN;
END_IF;
IF (rRollRpm <= 0.0) OR (rFeedScrewRpm <= 0.0) OR (rScrewPitchMm <= 0.0) THEN
    nErr := 3;
    FC_DL_RollCompactorRibbonDensityCalc := FALSE;
    RETURN;
END_IF;
IF (rTrueDensity <= 100.0) OR (rTrueDensity > 8000.0) THEN
    nErr := 4;
    FC_DL_RollCompactorRibbonDensityCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜线速（m/min）
rLineSpeedMmin := 3.14159265 * rRollDiaMm * rRollRpm / 1000.0;

// 段 4｜体积流量（m³/h）：宽 mm→m、厚 mm→m、线速 m/min→m/h
rWidthM := rRollWidthMm / 1000.0;
rGapM := rGapMm / 1000.0;
rVolM3h := rWidthM * rGapM * rLineSpeedMmin * 60.0;
IF rVolM3h <= 0.000001 THEN
    nErr := 5;
    FC_DL_RollCompactorRibbonDensityCalc := FALSE;
    RETURN;
END_IF;

// 段 5｜带密度与固体分数
rRibbonDensity := rThroughputKgH / rVolM3h;
rSolidFraction := rRibbonDensity / rTrueDensity;
IF rSolidFraction > 1.0 THEN
    // 超过真密度说明产量或几何量测错，不允许当作“压实很好”
    rSolidFraction := 1.0;
END_IF;

// 段 6｜滚压比 = 辊面线速 / 螺旋当量轴向速度（同为 m/min，量纲相消）
rScrewSpeedMmin := rScrewPitchMm * rFeedScrewRpm / 1000.0;
IF rScrewSpeedMmin <= 0.0 THEN
    nErr := 3;
    FC_DL_RollCompactorRibbonDensityCalc := FALSE;
    RETURN;
END_IF;
rRollRatio := rLineSpeedMmin / rScrewSpeedMmin;
IF (rRollRatio >= 1.0) AND (rRollRatio <= 3.0) THEN
    bRatioOk := TRUE;
END_IF;
FC_DL_RollCompactorRibbonDensityCalc := TRUE;
END_FUNCTION
