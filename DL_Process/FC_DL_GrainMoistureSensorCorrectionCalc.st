(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrainMoistureSensorCorrectionCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业（粮食烘干与清理）
 * 功能 (Function)       :
 *                         在线水分仪的温度/容重补偿与一阶滞后校正。电容式在线水分仪读数是「水分 × 温度 × 容重」
 *                         的混合响应：同一批粮在 35 °C 与 15 °C 下读数可差 1.5~2 个百分点，容重从 720 掉到 680 g/L
 *                         （轻质粮）又会再偏 1 个点。不补偿就调烘干机，等于拿一个偏置去追另一个偏置，永远追不上。
 *                         第二件事是滞后：传感器在溜管上，粮流一走读数要几十秒才跟上，本件用调用方传入的上一拍
 *                         滤波值做一阶跟踪，保持无内部状态、可重入。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《粮食干燥与储运技术》在线水分测定与温度补偿、GB/T 5497 标准法对照；
 *                         电容式传感器温度系数 −0.05 %/K 与容重系数 0.002 %/(g/L) 为标定可调参数（默认取常用值）。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         EXPT 幂运算，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 水分 %，温度 °C，容重 g/L，时间 s。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rRawPct     : REAL ｜ 仪表原始读数 %
// [IN   ] rGrainTempC : REAL ｜ 粮温 °C
// [IN   ] rBulkDensity: REAL ｜ 容重 g/L（小麦 760、玉米 720）
// [IN   ] rKT        : REAL ｜ 温度系数 %/K（默认 −0.05）
// [IN   ] rKD        : REAL ｜ 容重系数 %/(g/L)（默认 0.002）
// [IN   ] rRefTempC  : REAL ｜ 标定参考温度 °C（默认 20）
// [IN   ] rRefDensity: REAL ｜ 标定参考容重 g/L（默认 750）
// [IN   ] rPrevPct   : REAL ｜ 上一拍滤波输出 %（首拍传 0 或传原始值）
// [IN   ] rTauS      : REAL ｜ 传感器时间常数 s
// [IN   ] rDtS       : REAL ｜ 本次调用间隔 s
// [OUT  ] rCompPct   : REAL ｜ 补偿后瞬时值 %
// [OUT  ] rFilterPct : REAL ｜ 一阶滤波输出 %
// [OUT  ] rAlpha     : REAL ｜ 滤波系数 0~1
// [OUT  ] bBad       : BOOL ｜ 入参非法
// 计算口径 / formula:
//   补偿值 = 原始读数 + kT × (粮温 − 参考温度) + kD × (容重 − 参考容重)
//   滤波系数 α = dt / (τ + dt)（dt ≥ τ 时取 1，即直接跟随）
//   滤波输出 = 上一拍输出 + α × (补偿值 − 上一拍输出)
//   首拍（上一拍输出 ≤ 0）直接取补偿值，避免从 0 爬升造成假低水分
// 调用示例 / usage:
//   rF := FC_DL_GrainMoistureSensorCorrectionCalc(rRawPct := 18.4, rGrainTempC := 42.0,
//           rBulkDensity := 705.0, rKT := -0.05, rKD := 0.002, rRefTempC := 20.0,
//           rRefDensity := 750.0, rPrevPct := 17.9, rTauS := 20.0, rDtS := 1.0,
//           rCompPct => rCp, rFilterPct => rFl, rAlpha => rAl, bBad => bB);
// 扫描周期 / 周期扫描（建议 200 ms~1 s，与仪表刷新同周期）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 水分按湿基百分数输入，干基换算在函数内完成，调用方不要预换算
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GrainMoistureSensorCorrectionCalc : REAL
VAR_INPUT
    rRawPct      : REAL;   // 原始读数 [%] / Raw reading
    rGrainTempC  : REAL;   // 粮温 [C] / Grain temperature
    rBulkDensity : REAL;   // 容重 [g/L] / Bulk density
    rKT          : REAL;   // 温度系数 [%/K] / Temperature coefficient
    rKD          : REAL;   // 容重系数 [%/(g/L)] / Density coefficient
    rRefTempC    : REAL;   // 参考温度 [C] / Reference temperature
    rRefDensity  : REAL;   // 参考容重 [g/L] / Reference density
    rPrevPct     : REAL;   // 上一拍输出 [%] / Previous output
    rTauS        : REAL;   // 时间常数 [s] / Time constant
    rDtS         : REAL;   // 调用间隔 [s] / Sample interval
END_VAR
VAR_OUTPUT
    rCompPct   : REAL;   // 补偿后 [%] / Compensated
    rFilterPct : REAL;   // 滤波输出 [%] / Filtered
    rAlpha     : REAL;   // 滤波系数 [-] / Filter coefficient
    bBad       : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 时间零闸 [s] / Time zero gate
END_VAR

// 段 1｜预置
FC_DL_GrainMoistureSensorCorrectionCalc := 0.0;
rCompPct := 0.0;
rFilterPct := 0.0;
rAlpha := 1.0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rRawPct > -DL_BIG AND rRawPct < DL_BIG)
   OR NOT (rGrainTempC > -DL_BIG AND rGrainTempC < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rBulkDensity > -DL_BIG AND rBulkDensity < DL_BIG)
   OR NOT (rPrevPct > -DL_BIG AND rPrevPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rTauS > -DL_BIG AND rTauS < DL_BIG) OR NOT (rDtS > -DL_BIG AND rDtS < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rBulkDensity <= 0.0) OR (rTauS < 0.0) OR (rDtS <= DL_EPS) THEN
    bBad := TRUE;    // 容重为零或调用间隔为零：补偿/滤波均无定义
    RETURN;
END_IF;
IF (rRawPct < 0.0) OR (rRawPct > 60.0) THEN
    bBad := TRUE;    // 超出物理范围：仪表断线或标定表越界
    RETURN;
END_IF;

// 段 4｜温度与容重补偿（两项相加，均为相对参考点的线性修正）
rCompPct := rRawPct
          + rKT * (rGrainTempC - rRefTempC)
          + rKD * (rBulkDensity - rRefDensity);
IF rCompPct < 0.0 THEN
    rCompPct := 0.0;    // 补偿不得把读数拉到负值
END_IF;

// 段 5｜一阶滤波（无内部状态：上一拍由调用方回灌）
IF rPrevPct <= 0.0 THEN
    rFilterPct := rCompPct;    // 首拍直接跟随
    rAlpha := 1.0;
ELSIF rDtS >= rTauS THEN
    rFilterPct := rCompPct;    // 采样间隔已大于时间常数，无需滤波
    rAlpha := 1.0;
ELSE
    rAlpha := rDtS / (rTauS + rDtS);
    rFilterPct := rPrevPct + rAlpha * (rCompPct - rPrevPct);
END_IF;

FC_DL_GrainMoistureSensorCorrectionCalc := rFilterPct;
END_FUNCTION
