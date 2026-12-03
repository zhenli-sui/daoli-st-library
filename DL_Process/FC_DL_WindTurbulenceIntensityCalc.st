(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindTurbulenceIntensityCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       :
 *   由 10 min 窗内的风速累加与平方累加反算湍流强度 TI=sigma/v_mean，并按
 *   IEC 61400-1 的 A/B/C 等级判定。用平方累加而不是存整段样本，是为了在 PLC 里
 *   只留两个累加器（10 min × 1 Hz 也是 600 个样本，存数组会顶爆内存）。
 *   注意 sigma 必须用样本标准差口径（有偏），与标准一致；用极差近似会低估 20% 以上。

 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61400-1:2019（载荷工况与湍流等级）、IEC 61400-12-1:2017（功率曲线与空气密度归一化）、GB/T 18451.2 风力发电机组功率特性、DNV-ST-0126 支撑结构疲劳、《风力发电机组设计与制造》气动与传动章、《风电场工程技术手册》尾流与限电章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯实数与整数运算，
 *                         零厂商私有库；不做通信收发，只做机组级工艺量计算
 * 接口约定 (Contract)   : 所有工程量用 REAL，单位写在参数注释里；风速 m/s、功率 kW、
 *                         温度 degC、时间 s。输出越界一律钳位并置标志，不向上抛异常
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   mean = SumV/N；sigma^2 = SumV2/N - mean^2（负值截 0 防浮点误差）
//   TI = sigma / mean；等级：TI<=0.12 判 C、<=0.14 判 B、<=0.16 判 A，超出为超 A
// 调用示例 / usage:
//   rTi := FC_DL_WindTurbulenceIntensityCalc(rSumSpeed := 4800.0, rSumSpeedSq := 40600.0,
//          nSamples := 600, rSigma => rSg, nClass => nCls, bValid => bOk);
// 扫描周期 / 100 ms（机组主控任务；10 min 统计窗由调用方累加）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_WindTurbulenceIntensityCalc : REAL
VAR_INPUT
    rSumSpeed   : REAL;   // 窗内风速累加 [m/s] / sum of speed
    rSumSpeedSq : REAL;   // 窗内风速平方累加 [(m/s)^2] / sum of squared speed
    nSamples    : INT;    // 样本数 [-] / sample count
END_VAR
VAR_OUTPUT
    rSigma  : REAL;   // 标准差 [m/s] / standard deviation
    rMean   : REAL;   // 平均风速 [m/s] / mean speed
    nClass  : INT;    // 1=A 2=B 3=C 0=超 A / turbulence class
    bValid  : BOOL;   // 样本足够 / valid
END_VAR
VAR CONSTANT
    DL_MINN : INT := 60;      // 最少样本数（10 min @ 6 s 亦满足）
    DL_A    : REAL := 0.16;   // A 级上限 [-]
    DL_B    : REAL := 0.14;   // B 级上限 [-]
    DL_C    : REAL := 0.12;   // C 级上限 [-]
END_VAR
VAR
    rN   : REAL;   // 样本数实数化
    rVar : REAL;   // 方差 [(m/s)^2]
END_VAR

// 段 1｜预置
rSigma := 0.0;
rMean := 0.0;
nClass := 0;
bValid := FALSE;

// 段 2｜样本闸与均值
IF nSamples < DL_MINN THEN
    RETURN;
END_IF;
rN := INT_TO_REAL(nSamples);
rMean := rSumSpeed / rN;
IF rMean <= 0.0 THEN
    RETURN;    // 静风段湍流强度无意义（分母为 0）
END_IF;

// 段 3｜方差（负值来自浮点误差，截 0）
rVar := rSumSpeedSq / rN - rMean * rMean;
IF rVar < 0.0 THEN
    rVar := 0.0;
END_IF;
rSigma := SQRT(rVar);

// 段 4｜等级判定
FC_DL_WindTurbulenceIntensityCalc := rSigma / rMean;
IF FC_DL_WindTurbulenceIntensityCalc <= DL_C THEN
    nClass := 3;
ELSIF FC_DL_WindTurbulenceIntensityCalc <= DL_B THEN
    nClass := 2;
ELSIF FC_DL_WindTurbulenceIntensityCalc <= DL_A THEN
    nClass := 1;
ELSE
    nClass := 0;    // 超 A 级：该机位选型需复核
END_IF;
bValid := TRUE;
END_FUNCTION
