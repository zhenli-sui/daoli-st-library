(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpotWeldNuggetDiameterCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车焊装
 * 功能 (Function)       : 点焊熔核直径估算。焊装车间判断一个焊点好坏，靠的是熔核直径
 *                         是否达到 4√t（t 为薄板厚度）——这是最通用的判据。熔核直径
 *                         无法在线直测，只能用电流、通电时间、板厚、电极压力四个参数
 *                         按经验式估算。三处必须落到公式里：① 熔核随热输入（I²t）增长
 *                         但不是线性，近似取 (I²t)^(1/3)；② 电流超过分流临界后直径
 *                         不再增长反而飞溅，必须给出"过流"标志而不是继续算大；③ 板厚
 *                         组合（2 层等厚 / 2 层不等厚 / 3 层）的等效厚度取"薄板厚度"，
 *                         用平均厚度会把 0.8+2.0 的组合算成合格，实际薄板已飞溅。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据点焊熔核最小直径 4√t 判据与
 *                         热输入 I²t 定标关系（JIS Z 3140 判据族）独立实现；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 电流 kA、时间 ms（周波数×20 已由上层折算）、板厚 mm、
 *                         压力 kN。本件为估算件，结论必须标注"需现场剥离标定"，
 *                         不得直接作为放行依据；bNeedCalib 恒置位。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCurrentKa   : REAL ｜ 焊接电流 kA
// [IN   ] rWeldTimeMs  : REAL ｜ 通电时间 ms
// [IN   ] rThickThinMm : REAL ｜ 薄板厚度 mm
// [IN   ] rThickThickMm: REAL ｜ 厚板厚度 mm
// [IN   ] rForceKn     : REAL ｜ 电极压力 kN
// [IN   ] nLayers      : INT  ｜ 板层数 2..3
// [IN   ] rCurrentCritKa: REAL｜ 分流临界电流 kA（超过即判过流）
// [OUT  ] rNuggetMm    : REAL ｜ 估算熔核直径 mm
// [OUT  ] rRequireMm   : REAL ｜ 判据要求的最小直径 4√t
// [OUT  ] rRatio       : REAL ｜ 直径余量比（≥1 合格）
// [OUT  ] bPass        : BOOL ｜ 直径达判据且未过流
// [OUT  ] bOverCurrent : BOOL ｜ 超临界，估算失效
// [OUT  ] bNeedCalib   : BOOL ｜ 恒为 TRUE（估算件，须现场标定）
// [OUT  ] bBad         : BOOL ｜ 参数非法
// [RET  ] 熔核直径 mm  : REAL
// 计算口径 / formula: d = K·(I²·t/1000)^(1/3)·(t_thin)^0.25·(1+0.02·(F-3))
//                     K 为材料系数（低碳钢 3.6），判据 d ≥ 4√t_thin
// 调用示例 / usage: r := FC_DL_SpotWeldNuggetDiameterCalc(rCurrentKa := 9.5, rWeldTimeMs := 220.0,
//   rThickThinMm := 0.8, rThickThickMm := 1.2, rForceKn := 3.0, nLayers := 2,
//   rCurrentCritKa := 12.0, rNuggetMm => rD, rRequireMm => rReq, rRatio => rRt,
//   bPass => bP, bOverCurrent => bOC, bNeedCalib => bCal, bBad => bBd);
// 扫描周期 / scan:  FUNCTION 无状态；每焊点结束后调用
// 运行环境 / env:   IEC 61131-3 标准 ST；EXPT/SQRT 内建
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SpotWeldNuggetDiameterCalc : REAL
VAR_INPUT
    rCurrentKa    : REAL;
    rWeldTimeMs   : REAL;
    rThickThinMm  : REAL;
    rThickThickMm : REAL;
    rForceKn      : REAL := 3.0;
    nLayers       : INT := 2;
    rCurrentCritKa: REAL := 12.0;
    rKFactor      : REAL := 3.6;
END_VAR
VAR_OUTPUT
    rNuggetMm    : REAL;
    rRequireMm   : REAL;
    rRatio       : REAL;
    bPass        : BOOL;
    bOverCurrent : BOOL;
    bNeedCalib   : BOOL;
    bBad         : BOOL;
END_VAR
VAR
    rHeat  : REAL;
    rForce : REAL;
END_VAR

FC_DL_SpotWeldNuggetDiameterCalc := 0.0;
rNuggetMm := 0.0;
rRequireMm := 0.0;
rRatio := 0.0;
bPass := FALSE;
bOverCurrent := FALSE;
bNeedCalib := TRUE;
bBad := FALSE;

IF (rCurrentKa <= 0.0) OR (rWeldTimeMs <= 0.0) OR (rThickThinMm <= 0.0)
   OR (rThickThickMm < rThickThinMm) OR (rForceKn <= 0.0) OR (rKFactor <= 0.0)
   OR (nLayers < 2) OR (nLayers > 3) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rRequireMm := 4.0 * SQRT(rThickThinMm);

// 分流临界：超过则熔核不再随电流增长，估算失效
IF (rCurrentCritKa > 0.0) AND (rCurrentKa > rCurrentCritKa) THEN
    bOverCurrent := TRUE;
    rNuggetMm := rRequireMm;     // 给判据值占位，同时用标志阻止放行
    rRatio := 1.0;
    FC_DL_SpotWeldNuggetDiameterCalc := rNuggetMm;
    RETURN;
END_IF;

// 热输入（kA²·ms → 归一化）
rHeat := rCurrentKa * rCurrentKa * rWeldTimeMs / 1000.0;

// 压力修正：压力不足 3 kN 时接触电阻上升、熔核偏大但易飞溅；压力过大则偏小
rForce := 1.0 + 0.02 * (rForceKn - 3.0);
IF rForce < 0.85 THEN
    rForce := 0.85;
END_IF;
IF rForce > 1.15 THEN
    rForce := 1.15;
END_IF;

// 不等厚：热量偏向厚板，薄板侧熔核略小，按厚度比 0.15 次幂折减
rNuggetMm := rKFactor * EXPT(rHeat, 1.0 / 3.0) * EXPT(rThickThinMm, 0.25)
             * EXPT(rThickThinMm / rThickThickMm, 0.15) * rForce;

rRatio := rNuggetMm / rRequireMm;
bPass := (rRatio >= 1.0) AND NOT bOverCurrent;

FC_DL_SpotWeldNuggetDiameterCalc := rNuggetMm;
END_FUNCTION
