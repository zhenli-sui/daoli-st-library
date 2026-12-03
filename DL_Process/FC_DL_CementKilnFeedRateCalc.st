(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementKilnFeedRateCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥窑（喂料-窑速-填充率）
 * 功能 (Function)       : 由喂料量、窑速、窑体尺寸核算物料停留时间与窑内填充率。
 *                         喂料与窑速必须**同时**看：只加喂料不提窑速，填充率上升，
 *                         料层变厚、传热变差，还容易结圈；只提窑速不加喂料，填充率
 *                         下降、料层薄，耐火砖暴露受热，寿命骤减。填充率的合理窗口很窄
 *                         （一般 8~12%），故本件把三者绑成一个核算件，输出填充率与
 *                         停留时间双指标。
 *                         停留时间用经验式 t=1.77L/(D·n·√β)（β 为倾角，度），该式在
 *                         D/n/β 常规范围内与示踪试验吻合 ±10%，超出范围只作趋势参考。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《水泥回转窑》物料运动与填充率章、
 *                         GB 50295 水泥工厂设计规范窑体参数；经验式系数取自回转窑
 *                         停留时间通用式，填充率判级为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；SQRT 为标准函数。
 * 接口约定 (Contract)   : 喂料 t/h，转速 r/min，直径/长度 m，倾角 °，堆密度 t/m³。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rFeedTph   : REAL ｜ 喂料量 t/h
// [IN   ] rKilnRpm   : REAL ｜ 窑转速 r/min
// [IN   ] rDiaM      : REAL ｜ 窑内径 m（衬砖后有效内径）
// [IN   ] rLenM      : REAL ｜ 窑长度 m
// [IN   ] rSlopeDeg  : REAL ｜ 窑倾角 °（通常 2.5~4.0）
// [IN   ] rRhoTpm3   : REAL ｜ 物料堆密度 t/m³（熟料料床约 1.4~1.6）
// [OUT  ] rResTimeMin: REAL ｜ 停留时间 min
// [OUT  ] rHoldT     : REAL ｜ 窑内持有量 t
// [OUT  ] rFillPct   : REAL ｜ 填充率 %
// [OUT  ] nLevel     : INT  ｜ 0 正常 1 边缘 2 越界
// [OUT  ] bBad       : BOOL ｜ 入参非法
// [RET  ] 填充率     : REAL ｜ %，非法时返回 -1.0
// 计算口径 / formula: t=1.77L/(D·n·√β)；持有量=喂料/60×t；填充率=持有量/(ρ·πD²/4·L)
// 调用示例 / usage:
//   rF := FC_DL_CementKilnFeedRateCalc(rFeedTph := 190.0, rKilnRpm := 3.6, rDiaM := 4.0,
//           rLenM := 60.0, rSlopeDeg := 3.5, rRhoTpm3 := 1.5,
//           rResTimeMin => rTm, rHoldT => rHd, rFillPct => rFp,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 慢周期（10~30 s；喂料与窑速本身有惯性，采样过密只增噪）
// 运行环境 / env:   IEC 61131-3 标准 ST；干法长窑口径，预热器窑停留时间偏短需另校
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementKilnFeedRateCalc : REAL
VAR_INPUT
    rFeedTph  : REAL;   // 喂料量 [t/h] / Feed rate [t/h]
    rKilnRpm  : REAL;   // 窑转速 [r/min] / Kiln speed [r/min]
    rDiaM     : REAL;   // 窑内径 [m] / Effective diameter [m]
    rLenM     : REAL;   // 窑长 [m] / Kiln length [m]
    rSlopeDeg : REAL;   // 倾角 [deg] / Slope [deg]
    rRhoTpm3  : REAL;   // 堆密度 [t/m3] / Bulk density [t/m3]
END_VAR
VAR_OUTPUT
    rResTimeMin : REAL;   // 停留时间 [min] / Residence time [min]
    rHoldT      : REAL;   // 持有量 [t] / Material hold-up [t]
    rFillPct    : REAL;   // 填充率 [%] / Filling degree [%]
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rVolM3 : REAL;   // 窑有效容积 [m3] / Effective volume [m3]
    rCapT  : REAL;   // 满窑容量 [t] / Full capacity [t]
    rRoot  : REAL;   // 倾角开方 [-] / Square root of slope [-]
END_VAR
VAR CONSTANT
    DL_BIG    : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS    : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_K_TIME : REAL := 1.77;     // 停留时间经验系数 [-] / Residence coefficient
    DL_FILL_LO: REAL := 8.0;      // 填充率下限 [%] / Fill lower bound
    DL_FILL_HI: REAL := 12.0;     // 填充率上限 [%] / Fill upper bound
    DL_BAND   : REAL := 3.0;      // 边缘带宽 [%] / Marginal band
END_VAR

// 段 1｜预置
FC_DL_CementKilnFeedRateCalc := -1.0;
rResTimeMin := 0.0;
rHoldT := 0.0;
rFillPct := 0.0;
nLevel := 0;
bBad := FALSE;
rVolM3 := 0.0;
rCapT := 0.0;
rRoot := 0.0;

// 段 2｜非有限拦截
IF NOT (rFeedTph > -DL_BIG AND rFeedTph < DL_BIG)
   OR NOT (rKilnRpm > -DL_BIG AND rKilnRpm < DL_BIG)
   OR NOT (rDiaM > -DL_BIG AND rDiaM < DL_BIG)
   OR NOT (rLenM > -DL_BIG AND rLenM < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rSlopeDeg > -DL_BIG AND rSlopeDeg < DL_BIG)
   OR NOT (rRhoTpm3 > -DL_BIG AND rRhoTpm3 < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：转速、直径、长度、倾角、密度全部是分母或平方项，须为正
IF (rKilnRpm <= DL_EPS) OR (rDiaM <= DL_EPS) OR (rLenM <= DL_EPS) THEN
    bBad := TRUE;   // 停窑时停留时间无定义
    RETURN;
END_IF;
IF (rSlopeDeg <= 0.0) OR (rRhoTpm3 <= DL_EPS) OR (rFeedTph < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜停留时间（经验式，倾角须开方）
rRoot := SQRT(rSlopeDeg);
rResTimeMin := DL_K_TIME * rLenM / (rDiaM * rKilnRpm * rRoot);

// 段 5｜持有量与填充率
rHoldT := (rFeedTph / 60.0) * rResTimeMin;
rVolM3 := 3.14159265 * rDiaM * rDiaM / 4.0 * rLenM;
rCapT := rRhoTpm3 * rVolM3;
IF rCapT <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
rFillPct := rHoldT / rCapT * 100.0;

// 段 6｜分级：填充率窄窗口，偏低伤砖、偏高结圈
IF (rFillPct >= DL_FILL_LO) AND (rFillPct <= DL_FILL_HI) THEN
    nLevel := 0;
ELSIF (rFillPct >= DL_FILL_LO - DL_BAND) AND (rFillPct <= DL_FILL_HI + DL_BAND) THEN
    nLevel := 1;
ELSE
    nLevel := 2;
END_IF;

FC_DL_CementKilnFeedRateCalc := rFillPct;
END_FUNCTION
