(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindAirDensityPowerCorrect
 * 类型 (Type)           : FC（风电：湿空气密度与功率修正系数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       : 风功率与空气密度成正比，冬季高原/高温夏季的密度差可
 *                         达 ±12%。若不做密度修正，功率曲线评价会把"冷天超发"
 *                         当性能好、把"热天欠发"当故障。密度不能只用 p/(RT)
 *                         干空气式，湿空气要扣水蒸气分压（水分子量小，湿度高
 *                         反而降低密度）。本件按湿空气状态方程算密度，输出相对
 *                         标准状态（1.225 kg/m3）的功率修正系数。
 *                         现场价值：功率曲线评价与 AGC 有功给定都需要这个系数，
 *                         否则同机型在不同季节的结论互相矛盾。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据湿空气状态方程与
 *                         IEC 61400-12-1 空气密度修正条款独立实现；未复制任何
 *                         源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 温度 °C、气压 hPa、相对湿度 %。饱和水汽压用
 *                         Magnus 式（6.1078×10^(7.5t/(237.3+t)) hPa）。密度
 *                         单位 kg/m3；修正系数 = ρ/1.225。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTempC     : REAL ｜ 环境温度（°C），−40~60
// [IN   ] rPressureHpa: REAL ｜ 大气压（hPa），典型 850~1030
// [IN   ] rRhPct     : REAL ｜ 相对湿度（%），0~100
// [OUT  ] rDensity   : REAL ｜ 湿空气密度（kg/m3）
// [OUT  ] rPowerFactor: REAL ｜ 功率修正系数（ρ/1.225）
// [OUT  ] rVaporHpa  : REAL ｜ 水蒸气分压（hPa）
// [OUT  ] bValid     : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_WindAirDensityPowerCorrect(rTempC := 32.0,
//     rPressureHpa := 1002.0, rRhPct := 78.0, rDensity => rRho,
//     rPowerFactor => rK, rVaporHpa => rPv, bValid => bOk);
//   P_corrected := P_measured / rK;   (* 折算到标准密度 *)
// 扫描周期 / scan:   纯函数；随气象采样（1~10s）调用；含 1 次 EXPT(10, x)
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_WindAirDensityPowerCorrect : INT
VAR_INPUT
    rTempC       : REAL;
    rPressureHpa : REAL;
    rRhPct       : REAL;
END_VAR
VAR_OUTPUT
    rDensity     : REAL;
    rPowerFactor : REAL;
    rVaporHpa    : REAL;
    bValid       : BOOL;
END_VAR
VAR
    rTk     : REAL;
    rPsv    : REAL;
    rPv     : REAL;
    rPd     : REAL;
    rExpo   : REAL;
    rRhoD   : REAL;
    rRhoV   : REAL;
END_VAR

FC_DL_WindAirDensityPowerCorrect := 0;
rDensity := 0.0;
rPowerFactor := 0.0;
rVaporHpa := 0.0;
bValid := FALSE;

IF (rTempC > -45.0) AND (rTempC < 60.0) AND (rPressureHpa > 500.0)
   AND (rPressureHpa < 1100.0) AND (rRhPct >= 0.0) AND (rRhPct <= 100.0) THEN

    (* 1) 绝对温度 K *)
    rTk := rTempC + 273.15;

    (* 2) 饱和水汽压（Magnus）：6.1078 × 10^(7.5t/(237.3+t))，hPa *)
    rExpo := (7.5 * rTempC) / (237.3 + rTempC);
    rPsv := 6.1078 * EXPT(10.0, rExpo);

    (* 3) 实际水汽分压 *)
    rPv := rPsv * (rRhPct / 100.0);
    rVaporHpa := rPv;

    (* 4) 干空气分压（hPa）→ Pa 后分别按各自气体常数计算密度 *)
    rPd := rPressureHpa - rPv;
    IF rPd < 0.0 THEN
        rPd := 0.0;
    END_IF
    rRhoD := (rPd * 100.0) / (287.05 * rTk);
    rRhoV := (rPv * 100.0) / (461.5 * rTk);
    rDensity := rRhoD + rRhoV;

    (* 5) 相对标准状态 1.225 kg/m3 的功率修正系数 *)
    rPowerFactor := rDensity / 1.225;
    bValid := TRUE;
ELSE
    FC_DL_WindAirDensityPowerCorrect := 1;
END_IF

END_FUNCTION
