(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementKilnRefractoryLifeCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥窑（耐火砖寿命）
 * 功能 (Function)       : 由筒体温度与热流密度反算耐火砖当前等效厚度并估算剩余寿命。
 *                         砖厚不能用"原始厚度减磨损"直接算——磨损速率并非常数，窑皮
 *                         脱落后会成倍上升。故用一维稳态导热反算：q=λΔT/d ⇒ d=λΔT/q，
 *                         这是**当前真实厚度**，与历史磨损无关，可作为寿命计算的新起点。
 *                         一维稳态假设忽略了砖缝、锚固件与挂窑皮，故结果偏保守（偏薄），
 *                         用于"提前多久备砖"的判断足够，不用于厚度验收。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Fourier 一维稳态导热与
 *                         GB 50295 水泥工厂设计规范窑衬要求；热流反算与寿命折算为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 温度 °C，热流 W/m²，导热系数 W/(m·K)，厚度 mm，磨损 mm/d。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rHotFaceC     : REAL ｜ 砖热面温度 °C（按烧成带物料温度取值）
// [IN   ] rShellTempC   : REAL ｜ 筒体外壁温度 °C（红外扫描值）
// [IN   ] rLambdaWmk    : REAL ｜ 砖导热系数 W/(m·K)（镁铬砖约 3.5）
// [IN   ] rHeatFluxWm2  : REAL ｜ 通过窑衬热流密度 W/m²（热流计或按燃料核算）
// [IN   ] rWearMmPerDay : REAL ｜ 当前磨损速率 mm/d
// [IN   ] rMinThkMm     : REAL ｜ 最小允许厚度 mm（换砖红线）
// [OUT  ] rRemainMm     : REAL ｜ 反算当前厚度 mm
// [OUT  ] rLifeDay      : REAL ｜ 剩余寿命 d
// [OUT  ] nLevel        : INT  ｜ 0 正常 1 临近换砖 2 已到红线
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 剩余寿命      : REAL ｜ d，非法时返回 -1.0
// 计算口径 / formula: d=λ(Thot−Tshell)/q；寿命=(d−dmin)/磨损速率
// 调用示例 / usage:
//   rL := FC_DL_CementKilnRefractoryLifeCalc(rHotFaceC := 1450.0, rShellTempC := 320.0,
//           rLambdaWmk := 3.5, rHeatFluxWm2 := 12500.0, rWearMmPerDay := 0.6,
//           rMinThkMm := 80.0, rRemainMm => rRm, rLifeDay => rLf,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 慢周期（1~5 min；砖厚变化以天计，过快刷新无意义且放大噪声）
// 运行环境 / env:   IEC 61131-3 标准 ST；一维稳态口径，含多层砖（工作层+保温层）须逐层核算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementKilnRefractoryLifeCalc : REAL
VAR_INPUT
    rHotFaceC     : REAL;   // 热面温度 [C] / Hot face temperature [C]
    rShellTempC   : REAL;   // 筒体温度 [C] / Shell temperature [C]
    rLambdaWmk    : REAL;   // 导热系数 [W/(m*K)] / Conductivity [W/(m*K)]
    rHeatFluxWm2  : REAL;   // 热流密度 [W/m2] / Heat flux [W/m2]
    rWearMmPerDay : REAL;   // 磨损速率 [mm/d] / Wear rate [mm/d]
    rMinThkMm     : REAL;   // 最小厚度 [mm] / Minimum thickness [mm]
END_VAR
VAR_OUTPUT
    rRemainMm : REAL;   // 当前厚度 [mm] / Current thickness [mm]
    rLifeDay  : REAL;   // 剩余寿命 [d] / Remaining life [d]
    nLevel    : INT;    // 等级 / Level
    bBad      : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDT  : REAL;   // 温差 [K] / Temperature drop [K]
    rThkM: REAL;   // 厚度 [m] / Thickness [m]
END_VAR
VAR CONSTANT
    DL_BIG    : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS    : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_M_MM   : REAL := 1000.0;   // m→mm 换算 [-] / m to mm
    DL_LIFE_W : REAL := 30.0;     // 备砖提前期 [d] / Procurement lead time [d]
END_VAR

// 段 1｜预置
FC_DL_CementKilnRefractoryLifeCalc := -1.0;
rRemainMm := 0.0;
rLifeDay := 0.0;
nLevel := 0;
bBad := FALSE;
rDT := 0.0;
rThkM := 0.0;

// 段 2｜非有限拦截
IF NOT (rHotFaceC > -DL_BIG AND rHotFaceC < DL_BIG)
   OR NOT (rShellTempC > -DL_BIG AND rShellTempC < DL_BIG)
   OR NOT (rLambdaWmk > -DL_BIG AND rLambdaWmk < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rHeatFluxWm2 > -DL_BIG AND rHeatFluxWm2 < DL_BIG)
   OR NOT (rWearMmPerDay > -DL_BIG AND rWearMmPerDay < DL_BIG)
   OR NOT (rMinThkMm > -DL_BIG AND rMinThkMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：热流与导热系数为正；热面须高于外壁（否则传热方向反了）
IF (rLambdaWmk <= DL_EPS) OR (rHeatFluxWm2 <= DL_EPS) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rWearMmPerDay <= 0.0 THEN
    bBad := TRUE;   // 磨损为 0 表示无寿命概念，必是标定缺失
    RETURN;
END_IF;
IF rMinThkMm <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
rDT := rHotFaceC - rShellTempC;
IF rDT <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜一维稳态导热反算厚度
rThkM := rLambdaWmk * rDT / rHeatFluxWm2;
rRemainMm := rThkM * DL_M_MM;

// 段 5｜剩余寿命
IF rRemainMm <= rMinThkMm THEN
    rLifeDay := 0.0;
    nLevel := 2;    // 已到换砖红线
ELSE
    rLifeDay := (rRemainMm - rMinThkMm) / rWearMmPerDay;
    IF rLifeDay < DL_LIFE_W THEN
        nLevel := 1;   // 不足备砖周期，须下单
    ELSE
        nLevel := 0;
    END_IF;
END_IF;

FC_DL_CementKilnRefractoryLifeCalc := rLifeDay;
END_FUNCTION
