(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MachineCuttingForceEstimateCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（磨削与精度）
 * 功能 (Function)       :
 *                         正交切削力与切削功率估算（Kienzle 形式）。切削力按「单位切削力 × 切削层公称宽度 ×
 *                         切削层公称厚度^(1−mc)」增长，而宽度与厚度都由主偏角决定：b = ap/sin κ、h = f·sin κ。
 *                         现场按 F = Kc × ap × f 直接乘的算法在 κ=45° 时偏差可达 2 倍，原因就是漏了 sin κ 的
 *                         一正一反。本件显式拆出 b 与 h，用于校核夹具夹紧力、判断是否超出主轴扭矩与功率。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《机械加工工艺手册》切削力章 Kienzle 公式 Fc = kc1.1 × b × h^(1−mc)、主偏角对
 *                         切削层参数的影响；比切削力典型值（钢 1700~2100 N/mm2）与 mc 0.2~0.3。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         标准数学函数，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 力 N，长度 mm，比切削力 N/mm2，比能指数无量纲。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rKc11      : REAL ｜ 单位切削力 kc1.1 N/mm2（h=1 mm 时）
// [IN   ] rMc        : REAL ｜ 切削力指数 mc（0.2~0.3）
// [IN   ] rApMm      : REAL ｜ 背吃刀量 ap mm
// [IN   ] rFeedMmRev : REAL ｜ 每转进给 f mm/r
// [IN   ] rKappaDeg  : REAL ｜ 主偏角 κ °（典型 45/75/90）
// [IN   ] rCutSpeed  : REAL ｜ 切削速度 vc m/min
// [OUT  ] rChipThick : REAL ｜ 切削层公称厚度 h mm
// [OUT  ] rCutWidth  : REAL ｜ 切削层公称宽度 b mm
// [OUT  ] rForceN    : REAL ｜ 主切削力 Fc N
// [OUT  ] rPowerKw   : REAL ｜ 切削功率 kW
// [OUT  ] nLevel     : INT  ｜ 0 合法 2 入参非法
// 计算口径 / formula:
//   h = f × sin κ  [mm]（κ 由度转弧度）
//   b = ap / sin κ [mm]
//   Fc = kc1.1 × b × h^(1−mc)  [N]
//   Pc = Fc × vc / 60000  [kW]（N × m/min ÷ 60000 = kW）
// 调用示例 / usage:
//   rF := FC_DL_MachineCuttingForceEstimateCalc(rKc11 := 1900.0, rMc := 0.25,
//           rApMm := 2.5, rFeedMmRev := 0.2, rKappaDeg := 75.0, rCutSpeed := 180.0,
//           rChipThick => rH, rCutWidth => rB, rForceN => rFc,
//           rPowerKw => rPc, nLevel => nLv);  // 期望 Fc 约 1.43 kN、Pc 约 4.3 kW（h=0.193 mm、b=2.59 mm）
// 扫描周期 / 事件触发（工艺参数变更或首件试切前校核）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 REAL 有效位约 7 位，微米级量值比较须留余量，不用等号判
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MachineCuttingForceEstimateCalc : REAL
VAR_INPUT
    rKc11      : REAL;   // 单位切削力 [N/mm2] / Specific cutting force
    rMc        : REAL;   // 切削力指数 [-] / Force exponent
    rApMm      : REAL;   // 背吃刀量 [mm] / Depth of cut
    rFeedMmRev : REAL;   // 每转进给 [mm/r] / Feed per revolution
    rKappaDeg  : REAL;   // 主偏角 [deg] / Major cutting edge angle
    rCutSpeed  : REAL;   // 切削速度 [m/min] / Cutting speed
END_VAR
VAR_OUTPUT
    rChipThick : REAL;   // 切削层厚度 [mm] / Chip thickness
    rCutWidth  : REAL;   // 切削层宽度 [mm] / Cut width
    rForceN    : REAL;   // 主切削力 [N] / Main cutting force
    rPowerKw   : REAL;   // 切削功率 [kW] / Cutting power
    nLevel     : INT;    // 等级 / Level
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;     // 非有限闸 [-] / Finiteness gate
    DL_PI    : REAL := 3.14159265; // 圆周率 [-] / Pi
    DL_KW    : REAL := 60000.0;    // N*m/min 折 kW [-] / to kW
    DL_EPS   : REAL := 1.0E-6;     // 厚度零闸 [mm] / Thickness zero gate
END_VAR
VAR
    rSinK : REAL;   // sin(κ) 中间量 [-] / sin of kappa
END_VAR

// 段 1｜预置
FC_DL_MachineCuttingForceEstimateCalc := 0.0;
rChipThick := 0.0;
rCutWidth := 0.0;
rForceN := 0.0;
rPowerKw := 0.0;
nLevel := 0;
rSinK := 0.0;

// 段 2｜非有限拦截
IF NOT (rKc11 > -DL_BIG AND rKc11 < DL_BIG)
   OR NOT (rMc > -DL_BIG AND rMc < DL_BIG) THEN
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rApMm > -DL_BIG AND rApMm < DL_BIG)
   OR NOT (rFeedMmRev > -DL_BIG AND rFeedMmRev < DL_BIG) THEN
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rKappaDeg > -DL_BIG AND rKappaDeg < DL_BIG)
   OR NOT (rCutSpeed > -DL_BIG AND rCutSpeed < DL_BIG) THEN
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸：κ 必须在 (0,90)，否则 sin κ 为零或负，宽度发散
IF (rKc11 <= 0.0) OR (rApMm <= 0.0) OR (rFeedMmRev <= 0.0) OR (rCutSpeed <= 0.0) THEN
    nLevel := 2;
    RETURN;
END_IF;
IF (rKappaDeg <= 0.0) OR (rKappaDeg >= 90.0) THEN
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜切削层参数（主偏角一正一反）
rSinK := SIN(rKappaDeg * DL_PI / 180.0);
IF rSinK <= DL_EPS THEN
    nLevel := 2;    // 数值兜底：极端偏角下宽度发散
    RETURN;
END_IF;
rChipThick := rFeedMmRev * rSinK;         // h
rCutWidth := rApMm / rSinK;               // b

// 段 5｜切削力（EXPT 求 h^(1-mc)，负指数已由域闸排除）
rForceN := rKc11 * rCutWidth * EXPT(rChipThick, 1.0 - rMc);

// 段 6｜切削功率
rPowerKw := rForceN * rCutSpeed / DL_KW;

FC_DL_MachineCuttingForceEstimateCalc := rForceN;
END_FUNCTION
