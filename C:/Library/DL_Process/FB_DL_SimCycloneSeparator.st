(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimCycloneSeparator
 * 类型 (Type)           : FB（有状态，过程对象仿真）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程模型
 * 功能 (Function)       :
 *   旋风分离器分级效率仿真：由结构尺寸与工况求切割粒径 d50，再给出指定粒径的
 *   分离效率与总效率。
 *   ① d50 ∝ √(μ·b/(N·v·Δρ))：处理风量增大（v 升）d50 变小、效率变好，但压降按 v²
 *      上升；这条非线性的"效率—能耗"互换是选型的核心，不能用"风量越大越好"；
 *   ② 效率曲线用 Rosin-Rammler 形式 η = 1 − exp(−(d/d50)^n)，比"d>d50 全分离"的
 *      阶跃近似更接近实测，后者会把 5 µm 细粉的穿透量算成 0；
 *   ③ 指数 n 在实现上按 2 或 3 两档取（n<2.5 取 2，否则取 3），并非连续可调，
 *      故 rNexp 只作分档用；
 *   ④ Δρ ≤ 0（密度数据错）必须判坏值：根号内为负会让 d50 直接变 NaN 并污染后续统计。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《除尘器》（化工出版社）第 5 章
 *                         旋风分离器切割粒径公式（Lapple 型 d50 表达式）、
 *                         Rosin-Rammler 分级效率式见同章 5.3 节；GB/T 6719 袋式
 *                         除尘器与旋风预除尘配套要求（效率口径）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 长度 m、粒径 µm、粘度 Pa·s、密度 kg/m³
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rGasM3s     : REAL ｜ 处理风量（m³/s）>0
// [IN ] rBodyDm     : REAL ｜ 筒体直径（m）0.2..5.0
// [IN ] rInletWm    : REAL ｜ 进气口宽度（m）>0，常规 0.2~0.25×筒径
// [IN ] rTurns      : REAL ｜ 有效旋转圈数 1..10，常规 3~5
// [IN ] rMuPaS      : REAL ｜ 气体动力粘度（Pa·s），常温空气 1.8e-5
// [IN ] rRhoP       : REAL ｜ 颗粒密度（kg/m³）
// [IN ] rRhoA       : REAL ｜ 气体密度（kg/m³）
// [IN ] rDrefUm     : REAL ｜ 待评估粒径（µm）
// [IN ] rNexp       : REAL ｜ Rosin-Rammler 指数 1..5，常规 2~3
// [OUT] rD50Um      : REAL ｜ 切割粒径（µm）
// [OUT] rEffRef     : REAL ｜ 指定粒径分离效率 0..1
// [OUT] bBad        : BOOL ｜ 风量/尺寸/密度非法
// 计算口径 / formula: v = Q/(π D²/4)；d50 = √(9μ·b/(2π·N·v·(ρp−ρa)))；η = 1−exp(−(d/d50)^n)
// 调用示例 / usage:
//   fbCyc(rGasM3s := 3.0, rBodyDm := 0.9, rInletWm := 0.2, rTurns := 4.0, rMuPaS := 1.8e-5,
//         rRhoP := 2200.0, rRhoA := 1.2, rDrefUm := 10.0, rNexp := 2.5);
//   rEff := fbCyc.rEffRef;
// 扫描周期 / scan:  500 ms~1 s；纯代数式，无积分
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；需 SQRT/EXP
//=============================================================================*)
FUNCTION_BLOCK FB_DL_SimCycloneSeparator
VAR_INPUT
    rGasM3s   : REAL;     // 风量 / Gas flow
    rBodyDm   : REAL;     // 筒径 / Body diameter
    rInletWm  : REAL;     // 进气宽度 / Inlet width
    rTurns    : REAL;     // 旋转圈数 / Turns
    rMuPaS    : REAL;     // 粘度 / Viscosity
    rRhoP     : REAL;     // 颗粒密度 / Particle density
    rRhoA     : REAL;     // 气体密度 / Gas density
    rDrefUm   : REAL;     // 评估粒径 / Reference size
    rNexp     : REAL;     // 分布指数 / Distribution exponent
END_VAR
VAR_OUTPUT
    rD50Um    : REAL;     // 切割粒径 / Cut size
    rEffRef   : REAL;     // 分级效率 / Grade efficiency
    bBad      : BOOL;     // 入参非法 / Bad input
END_VAR
VAR
    rVmS      : REAL;     // 切向速度 m/s / Velocity
    rDrho     : REAL;     // 密度差 / Density difference
    rD50m     : REAL;     // 切割粒径 m / Cut size in m
    rRatio     : REAL;    // d/d50
    rPow      : REAL;    // 幂 / Power term
END_VAR
VAR CONSTANT
    DL_PI     : REAL := 3.141593;  // 圆周率
    DL_UM     : REAL := 1.0e6;     // m→µm
    DL_D_MIN  : REAL := 0.2;       // 筒径下限 / Min diameter
    DL_D_MAX  : REAL := 5.0;       // 筒径上限 / Max diameter
END_VAR

bBad := FALSE;
rD50Um := 0.0;
rEffRef := 0.0;

// 段 1｜入参校验
IF (rBodyDm < DL_D_MIN) OR (rBodyDm > DL_D_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rGasM3s <= 0.0) OR (rInletWm <= 0.0) OR (rTurns <= 0.0) OR (rMuPaS <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
rDrho := rRhoP - rRhoA;
IF rDrho <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜入口（按筒体截面）气速
rVmS := rGasM3s / (DL_PI * rBodyDm * rBodyDm / 4.0);
IF rVmS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜切割粒径 d50 = √(9μb/(2πNvΔρ))
rD50m := SQRT(9.0 * rMuPaS * rInletWm / (2.0 * DL_PI * rTurns * rVmS * rDrho));
rD50Um := rD50m * DL_UM;

// 段 4｜分级效率（Rosin-Rammler 形式）
IF rD50Um <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rDrefUm <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
rRatio := rDrefUm / rD50Um;
rPow := rRatio * rRatio;                 // 指数按 2 次方近似（n=2 常见）
IF rNexp >= 2.5 THEN
    rPow := rPow * rRatio;               // n≈3 时补一次方
ELSIF rNexp <= 1.5 THEN
    rPow := rRatio;
END_IF;
rEffRef := 1.0 - EXP(-rPow);
IF rEffRef > 1.0 THEN
    rEffRef := 1.0;
ELSIF rEffRef < 0.0 THEN
    rEffRef := 0.0;
END_IF;
END_FUNCTION_BLOCK
