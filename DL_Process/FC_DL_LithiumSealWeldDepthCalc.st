(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumSealWeldDepthCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电（电芯装配 / 激光封口焊）
 * 功能 (Function)       : 激光封口焊的能量密度与熔深估算。封口焊是电芯的最后一道
 *                         密封，熔深不足则密封不良（漏液、水汽进入，HF 生成，
 *                         循环寿命断崖），熔深过大则烧穿壳体、损伤内部隔膜与
 *                         电解液（局部高温分解，产气）。所以熔深必须落在窗口内，
 *                         而熔深的直接量没有在线手段，只能由能量密度推算。
 *                         能量密度用 E = P/(v×d)（W/(mm/s × mm) = J/mm²），这里
 *                         最常被写错的是速度单位：产线给的常是 mm/s，但设备界面
 *                         有时是 m/min，混用会让 E 差 60 倍——表现是"熔深算出来
 *                         只有几微米"，于是操作员把功率拉到 3 倍，直接烧穿。
 *                         本件在入参注释里锁定 mm/s，并加一道合理性闸：E 超出
 *                         0.1~50 J/mm² 即判入参可疑而不是继续算。
 *                         吸收率必须作为入参给（铝壳对 1064 nm 吸收率低且随表面
 *                         状态变化大，镀镍层与氧化层能差一倍），本件不猜。
 *                         熔深按"单位能量密度熔深系数"线性折算，系数由工艺标定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《锂离子电池制造工艺》
 *                         激光封口焊接章、GB/T 31485 动力电池安全要求与试验方法；
 *                         能量密度窗口与熔深线性标定为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 功率 W，速度 mm/s，光斑 mm，熔深 µm，能量密度 J/mm²。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rPowerW        : REAL ｜ 激光功率 W
// [IN   ] rSpeedMmS      : REAL ｜ 焊接速度 mm/s（不是 m/min）
// [IN   ] rSpotDiaMm     : REAL ｜ 光斑直径 mm
// [IN   ] rAbsorptivityPct: REAL ｜ 材料吸收率 %
// [IN   ] rKUmPerJmm2    : REAL ｜ 熔深系数 µm 每 (J/mm²)（工艺标定）
// [IN   ] rMinDepthUm    : REAL ｜ 熔深下限 µm
// [IN   ] rTargetDepthUm : REAL ｜ 目标熔深 µm
// [IN   ] rMaxDepthUm    : REAL ｜ 熔深上限 µm（烧穿阈值）
// [OUT  ] rEnergyJmm2   : REAL ｜ 能量密度 J/mm²
// [OUT  ] rDepthUm      : REAL ｜ 估算熔深 µm
// [OUT  ] rDevPct       : REAL ｜ 相对目标偏差 %
// [OUT  ] nLevel        : INT  ｜ 0 合格 1 边缘 2 不足/烧穿或入参非法
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 估算熔深 µm   : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   能量密度 J/mm² = 功率 W /(速度 mm/s × 光斑 mm)
//   熔深 µm = 能量密度 × 吸收率/100 × 熔深系数
// 调用示例 / usage:
//   rD := FC_DL_LithiumSealWeldDepthCalc(rPowerW := 1200.0, rSpeedMmS := 180.0,
//           rSpotDiaMm := 0.30, rAbsorptivityPct := 35.0, rKUmPerJmm2 := 55.0,
//           rMinDepthUm := 200.0, rTargetDepthUm := 280.0, rMaxDepthUm := 380.0,
//           rEnergyJmm2 => rEj, rDepthUm => rDp, rDevPct => rDv,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 中周期（100~500 ms；随焊接程序段切换刷新）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  纯四则，系数与吸收率为标定量
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumSealWeldDepthCalc : REAL
VAR_INPUT
    rPowerW         : REAL;   // 功率 [W] / Laser power [W]
    rSpeedMmS       : REAL;   // 速度 [mm/s] / Weld speed [mm/s]
    rSpotDiaMm      : REAL;   // 光斑 [mm] / Spot diameter [mm]
    rAbsorptivityPct: REAL;   // 吸收率 [%] / Absorptivity [%]
    rKUmPerJmm2     : REAL;   // 熔深系数 [um/(J/mm2)] / Depth coefficient
    rMinDepthUm     : REAL;   // 熔深下限 [um] / Min depth [um]
    rTargetDepthUm  : REAL;   // 目标熔深 [um] / Target depth [um]
    rMaxDepthUm     : REAL;   // 熔深上限 [um] / Max depth [um]
END_VAR
VAR_OUTPUT
    rEnergyJmm2 : REAL;   // 能量密度 [J/mm2] / Energy density [J/mm2]
    rDepthUm    : REAL;   // 熔深 [um] / Weld depth [um]
    rDevPct     : REAL;   // 偏差 [%] / Deviation [%]
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_E_LO  : REAL := 0.1;      // 能量密度合理下限 [J/mm2] / Energy lower bound
    DL_E_HI  : REAL := 50.0;     // 能量密度合理上限 [J/mm2] / Energy upper bound
    DL_NEAR  : REAL := 0.1;      // 接近窗口比例 [-] / Near-window fraction
END_VAR

// 段 1｜预置
FC_DL_LithiumSealWeldDepthCalc := -1.0;
rEnergyJmm2 := 0.0;
rDepthUm := 0.0;
rDevPct := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rPowerW > -DL_BIG AND rPowerW < DL_BIG)
   OR NOT (rSpeedMmS > -DL_BIG AND rSpeedMmS < DL_BIG)
   OR NOT (rSpotDiaMm > -DL_BIG AND rSpotDiaMm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rAbsorptivityPct > -DL_BIG AND rAbsorptivityPct < DL_BIG)
   OR NOT (rKUmPerJmm2 > -DL_BIG AND rKUmPerJmm2 < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rMinDepthUm > -DL_BIG AND rMinDepthUm < DL_BIG)
   OR NOT (rTargetDepthUm > -DL_BIG AND rTargetDepthUm < DL_BIG)
   OR NOT (rMaxDepthUm > -DL_BIG AND rMaxDepthUm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rPowerW <= 0.0) OR (rSpeedMmS <= DL_EPS) OR (rSpotDiaMm <= DL_EPS) THEN
    bBad := TRUE;   // 功率为零或速度/光斑为零，能量密度无定义
    nLevel := 2;
    RETURN;
END_IF;
IF (rAbsorptivityPct <= 0.0) OR (rAbsorptivityPct > 100.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF rKUmPerJmm2 <= 0.0 THEN
    bBad := TRUE;   // 未标定系数，不能外推
    nLevel := 2;
    RETURN;
END_IF;
IF (rMinDepthUm <= 0.0) OR (rMaxDepthUm <= rMinDepthUm) OR (rTargetDepthUm <= 0.0) THEN
    bBad := TRUE;   // 熔深窗口非法
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜能量密度（分母是速度×光斑，单位 mm²/s）
rEnergyJmm2 := rPowerW / (rSpeedMmS * rSpotDiaMm);
IF (rEnergyJmm2 < DL_E_LO) OR (rEnergyJmm2 > DL_E_HI) THEN
    bBad := TRUE;   // 超出合理区：多半速度单位用成 m/min 或功率量纲错
    nLevel := 2;
    RETURN;
END_IF;

// 段 5｜熔深估算
rDepthUm := rEnergyJmm2 * (rAbsorptivityPct / 100.0) * rKUmPerJmm2;

// 段 6｜判级：不足与烧穿方向不同，都 2 级
rDevPct := (rDepthUm - rTargetDepthUm) / rTargetDepthUm * 100.0;
IF rDepthUm < rMinDepthUm THEN
    nLevel := 2;    // 熔深不足：密封不良
ELSIF rDepthUm > rMaxDepthUm THEN
    nLevel := 2;    // 烧穿：伤隔膜与电解液
ELSIF (rDevPct > (rMaxDepthUm - rTargetDepthUm) / rTargetDepthUm * 100.0 * (1.0 - DL_NEAR))
   OR (rDevPct < -(rTargetDepthUm - rMinDepthUm) / rTargetDepthUm * 100.0 * (1.0 - DL_NEAR)) THEN
    nLevel := 1;    // 贴窗口边缘
END_IF;

FC_DL_LithiumSealWeldDepthCalc := rDepthUm;
END_FUNCTION
