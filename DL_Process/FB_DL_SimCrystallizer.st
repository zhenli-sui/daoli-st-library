(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimCrystallizer
 * 类型 (Type)           : FB（有状态，过程对象仿真）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程模型
 * 功能 (Function)       :
 *   连续结晶器（DTB/FC 型）过饱和度与成核—生长动态：由进料浓度与晶浆浓度推进
 *   过饱和度 S，输出成核速率 B0、生长速率 G 与"是否需要加晶种"的判据。
 *   ① 结晶速率对过饱和度是**非线性**的：B0 ∝ (S−1)^b（b 常 2~4），S 从 1.05 到 1.15
 *      成核速率可差 3 倍以上，线性近似会让仿真完全失去细晶爆发的现象；
 *   ② S ≤ 1（不饱和）时成核与生长必须归零，而不是取负值——负生长率会让浓度反向
 *      发散，是这类模型最常见的数值事故；
 *   ③ 生长速率的单位用 µm/h 输出、内部按 m/s 计算，避免混算带来的 3.6e9 级误差。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《结晶过程原理》（化学工业
 *                         出版社）第 4 章 成核与生长动力学、Mullin《Crystallization》
 *                         第 4 版第 6.2 节（幂律成核式 B0 = kb·ΔC^b）、第 7.3 节
 *                         （生长速率与过饱和度关系）；DTB 结晶器结构见第 9.4 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 浓度 kg/m³（等效 g/L）、时间 s；系数需现场标定
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rFeedKgM3  : REAL ｜ 进料溶质浓度（kg/m³）
// [IN ] rConcKgM3  : REAL ｜ 晶浆液相溶质浓度（kg/m³）
// [IN ] rCsatKgM3  : REAL ｜ 操作温度下饱和浓度（kg/m³）>0
// [IN ] rTauS      : REAL ｜ 平均停留时间（s）>0
// [IN ] rKb        : REAL ｜ 成核系数（标定值）>0
// [IN ] rB         : REAL ｜ 成核指数 1.0..5.0
// [IN ] rKg        : REAL ｜ 生长系数（m/s per 单位过饱和度^g）>0
// [IN ] rG         : REAL ｜ 生长指数 0.5..3.0
// [IN ] rDtS       : REAL ｜ 步长（s）>0
// [IN ] rC0KgM3    : REAL ｜ 浓度初值（kg/m³），首次调用使用
// [OUT] rConcOut   : REAL ｜ 推进后的浓度（kg/m³）
// [OUT] rSuperSat  : REAL ｜ 过饱和度比 S = C/Csat
// [OUT] rGrowthUmH : REAL ｜ 生长速率（µm/h）
// [OUT] rNucleat   : REAL ｜ 成核速率 B0（1/(m³·s)）
// [OUT] bSeedNeed  : BOOL ｜ 建议加晶种（S > 1.20 且成核速率陡升）
// [OUT] bUnderSat  : BOOL ｜ 不饱和（S < 1，结晶停止，可能溶晶）
// [OUT] bBad       : BOOL ｜ 系数/步长非法
// 计算口径 / formula: S = C/Csat；G = kg·(S−1)^g；B0 = kb·(S−1)^b；dC/dt = (Cf−C)/τ − kDep·(S−1)^1.5
// 调用示例 / usage:
//   fbCry(rFeedKgM3 := 320.0, rConcKgM3 := 0.0, rCsatKgM3 := 280.0, rTauS := 3600.0,
//         rKb := 1.0e9, rB := 3.0, rKg := 2.0e-8, rG := 1.5, rDtS := 1.0, rC0KgM3 := 285.0);
//   IF fbCry.bSeedNeed THEN bAddSeed := TRUE; END_IF;
// 扫描周期 / scan:  1 s；显式欧拉，步长应远小于 τ
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；仅 REAL 幂运算用连乘近似
//=============================================================================*)
FUNCTION_BLOCK FB_DL_SimCrystallizer
VAR_INPUT
    rFeedKgM3  : REAL;    // 进料浓度 / Feed concentration
    rConcKgM3  : REAL;    // 当前浓度 / Current concentration
    rCsatKgM3  : REAL;    // 饱和浓度 / Saturation
    rTauS      : REAL;    // 停留时间 / Residence time
    rKb        : REAL;    // 成核系数 / Nucleation coefficient
    rB         : REAL;    // 成核指数 / Nucleation exponent
    rKg        : REAL;    // 生长系数 / Growth coefficient
    rG         : REAL;    // 生长指数 / Growth exponent
    rDtS       : REAL;    // 步长 / Step
    rC0KgM3    : REAL;    // 初值 / Initial concentration
END_VAR
VAR_OUTPUT
    rConcOut   : REAL;    // 浓度 / Concentration
    rSuperSat  : REAL;    // 过饱和度 / Supersaturation
    rGrowthUmH : REAL;    // 生长速率 / Growth rate
    rNucleat   : REAL;    // 成核速率 / Nucleation rate
    bSeedNeed  : BOOL;    // 建议晶种 / Seed needed
    bUnderSat  : BOOL;    // 不饱和 / Undersaturated
    bBad       : BOOL;    // 入参非法 / Bad input
END_VAR
VAR
    bInit      : BOOL;    // 初始化 / Initialised
    rC         : REAL;    // 状态浓度 / State concentration
    rDrv       : REAL;    // 过饱和度驱动力 S−1 / Driving force
    rGms       : REAL;    // 生长速率 m/s / Growth in m/s
    rDep       : REAL;    // 沉积项 / Deposition term
    rP2        : REAL;    // 中间量 / Temp
    rP3        : REAL;    // 中间量 / Temp
END_VAR
VAR CONSTANT
    DL_SEED_S  : REAL := 1.20;     // 晶种阈值 / Seed threshold
    DL_POW_MAX : REAL := 1.0e6;    // 幂次保护 / Power guard
    DL_UM_M    : REAL := 1.0e6;    // m→µm
    DL_SEC_H   : REAL := 3600.0;   // 秒/小时
    DL_KDEP    : REAL := 6.0e-4;   // 沉积系数 / Deposition coefficient
END_VAR

bBad := FALSE;
bSeedNeed := FALSE;
bUnderSat := FALSE;

// 段 1｜入参校验
IF (rCsatKgM3 <= 0.0) OR (rTauS <= 0.0) OR (rDtS <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rKb <= 0.0) OR (rKg <= 0.0) OR (rB <= 0.0) OR (rG <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜初值
IF NOT bInit THEN
    IF rConcKgM3 > 0.0 THEN
        rC := rConcKgM3;
    ELSE
        rC := rC0KgM3;
    END_IF;
    IF rC <= 0.0 THEN
        rC := rCsatKgM3;      // 缺省停在饱和点，不给发散起点
    END_IF;
    bInit := TRUE;
END_IF;

// 段 3｜过饱和度与驱动力
rSuperSat := rC / rCsatKgM3;
rDrv := rSuperSat - 1.0;
rGrowthUmH := 0.0;
rNucleat := 0.0;

IF rDrv <= 0.0 THEN
    // 段 3.1｜不饱和：结晶停止（不取负速率，避免浓度发散）
    bUnderSat := TRUE;
    rDep := 0.0;
ELSE
    // 段 3.2｜驱动力上限保护：S 超 2 倍时幂次会溢出，夹住并保持可观测
    IF rDrv > 1.0 THEN
        rDrv := 1.0;
    END_IF;
    rP2 := 1.0;
    rP3 := 1.0;
    rP2 := rDrv * rDrv;                          // 平方
    rP3 := rP2 * rDrv;                           // 立方
    IF rG = 1.0 THEN
        rGms := rKg * rDrv;
    ELSIF rG = 1.5 THEN
        rGms := rKg * rP2 * SQRT(rDrv);          // (S−1)^1.5
    ELSIF rG = 2.0 THEN
        rGms := rKg * rP2;
    ELSE
        rGms := rKg * rP3;                       // 其他指数按三次方近似
    END_IF;
    rGrowthUmH := rGms * DL_UM_M * DL_SEC_H;
    IF rB = 3.0 THEN
        rNucleat := rKb * rP3;
    ELSIF rB = 2.0 THEN
        rNucleat := rKb * rP2;
    ELSE
        rNucleat := rKb * rP3;
    END_IF;
    IF rNucleat > DL_POW_MAX THEN
        rNucleat := DL_POW_MAX;
    END_IF;
    rDep := DL_KDEP * rP2 * SQRT(rDrv);
END_IF;

// 段 4｜浓度推进：进料稀释/补充 − 结晶沉积
rC := rC + rDtS * ((rFeedKgM3 - rC) / rTauS - rDep);
IF rC < 0.0 THEN
    rC := 0.0;
END_IF;

// 段 5｜输出判据
rConcOut := rC;
rSuperSat := rC / rCsatKgM3;
bSeedNeed := (rSuperSat > DL_SEED_S) AND (rNucleat > (DL_POW_MAX * 0.01));
END_FUNCTION_BLOCK
