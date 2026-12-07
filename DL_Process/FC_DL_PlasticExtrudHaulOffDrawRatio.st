(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasticExtrudHaulOffDrawRatio
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑挤出（牵引拉伸比）
 * 功能 (Function)       :
 *   牵引拉伸比：牵引线速 ÷ 口模出料线速。出料线速由体积流量与口模断面算出，
 *   所以拉伸比会随产量漂移——只按"牵引速度表"设值，换产量后拉伸比就变了。
 * 溯源 (Origin)         : 道莅自研 · 依据 <挤出牵引装置操作手册> 第 2 节线速匹配 与 <流延/吹膜工艺> 出料线速定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 线速 m/min、产量 kg/h、密度 g/cm3、口模宽 mm、唇间隙 mm
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rOutKgH      产量 [kg/h]
//   rDensityGcm3 熔体密度 [g/cm3]
//   rDieWidthMm  口模有效宽度 [mm]
//   rLipGapMm    唇间隙 [mm]
//   rHaulMpm     牵引线速 [m/min]
// 计算口径 / formula:
//   area_cm2 = die_width/10 × lip_gap/10
//   v_die    = (out×1000/density) / area_cm2 / 60  出料线速 [m/min]
//   DR       = haul / v_die
// 调用示例 / usage:
//   rDR := FC_DL_PlasticExtrudHaulOffDrawRatio(rOutKgH := 380.0, rDensityGcm3 := 0.75,
//           rDieWidthMm := 600.0, rLipGapMm := 0.80, rHaulMpm := 32.0,
//           rVDueMpm => rVDue, bDrHigh => bHigh);
// 扫描周期 / 每 5 s（跟随产量变化）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasticExtrudHaulOffDrawRatio : REAL
VAR_INPUT
    rOutKgH      : REAL;  // 产量 [kg/h]
    rDensityGcm3 : REAL;  // 熔体密度 [g/cm3]
    rDieWidthMm  : REAL;  // 口模宽度 [mm]
    rLipGapMm    : REAL;  // 唇间隙 [mm]
    rHaulMpm     : REAL;  // 牵引线速 [m/min]
END_VAR
VAR_OUTPUT
    rVDueMpm     : REAL;  // 出料线速 [m/min]
    bDrHigh      : BOOL;  // TRUE = 拉伸比超过 20（易纵裂）
END_VAR
VAR CONSTANT
    DL_10    : REAL := 10.0;
    DL_60    : REAL := 60.0;
    DL_1000  : REAL := 1000.0;
    DL_DRMAX : REAL := 20.0;
    DL_ZERO  : REAL := 0.0001;
END_VAR
VAR
    rAreaCm2 : REAL;
    rVolCm3H : REAL;
    rDR : REAL;
END_VAR

// 段 1｜预置
rVDueMpm := 0.0;
bDrHigh := FALSE;
rDR := 0.0;

// 段 2｜口模断面与出料线速
rAreaCm2 := (rDieWidthMm / DL_10) * (rLipGapMm / DL_10);
IF (rAreaCm2 > DL_ZERO) AND (rDensityGcm3 > DL_ZERO) AND (rOutKgH > DL_ZERO) THEN
    rVolCm3H := rOutKgH * DL_1000 / rDensityGcm3;
    rVDueMpm := rVolCm3H / rAreaCm2 / DL_60;
END_IF;

// 段 3｜拉伸比
IF rVDueMpm > DL_ZERO THEN
    rDR := rHaulMpm / rVDueMpm;
    IF rDR > DL_DRMAX THEN
        bDrHigh := TRUE;
    END_IF;
END_IF;

FC_DL_PlasticExtrudHaulOffDrawRatio := rDR;
END_FUNCTION
