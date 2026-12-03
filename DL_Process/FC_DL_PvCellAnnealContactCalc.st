(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvCellAnnealContactCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏（电池片热处理 / 退火接触）
 * 功能 (Function)       : 退火（烧结）热预算与接触电阻的联合判定。接触好不好，取决
 *                         于"温度给够了没有"和"给久了没有"，只给其中一个是常见
 *                         误区：同一条带式炉，把温度设高但车速提上去，热预算反而
 *                         下降，接触电阻上升，而操作员看到的是"温度明明更高"。
 *                         所以本件用热预算 D = (T+273)×t（千 K·s）作为主控量，
 *                         其中 t 由加热段长度与带速算出，而不是直接用设定温度。
 *                         这里最容易错的是 t 的换算：带速单位 m/min，长度 m，
 *                         时间要乘 60 才是秒；漏乘 60 会让热预算低 60 倍，落在
 *                         "严重欠烧"区间，于是有人把温度往上加 100 K 去凑——真因
 *                         是单位错，结果把片子烧穿。
 *                         另外，热预算窗口是双侧的：欠烧 → 接触电阻高、FF 低；
 *                         过烧 → 铝浆穿结、并联电阻下降、漏电上升。所以两侧都
 *                         判 2 级，且方向不同，不能合并成"超差"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《晶体硅太阳电池制造技术》
 *                         烧结与接触形成章（热预算与接触电阻）、IEC 60904-1；
 *                         热预算双侧窗口与带速换算口径为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 温度 °C，带速 m/min，长度 m，接触电阻 mΩ·cm²，热预算 千K·s。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSetTempC      : REAL ｜ 峰值区设定温度 °C
// [IN   ] rBeltSpeedMpm : REAL ｜ 网带速度 m/min
// [IN   ] rHeatedLenM   : REAL ｜ 峰值区有效加热长度 m
// [IN   ] rBudgetMin    : REAL ｜ 热预算下限 千K·s
// [IN   ] rBudgetMax    : REAL ｜ 热预算上限 千K·s
// [IN   ] rContactRho   : REAL ｜ 接触电阻率 mΩ·cm²
// [IN   ] rTargetRho    : REAL ｜ 接触电阻率目标 mΩ·cm²
// [IN   ] rRhoLimit     : REAL ｜ 接触电阻率上限 mΩ·cm²
// [OUT  ] rDwellSec     : REAL ｜ 峰值区停留时间 s
// [OUT  ] rBudgetKS     : REAL ｜ 热预算 千K·s
// [OUT  ] rMarginPct    : REAL ｜ 距最近窗口边界的余量 %（负=越界）
// [OUT  ] nLevel        : INT  ｜ 0 合格 1 接近窗口 2 欠烧/过烧/接触超限/入参非法
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 热预算 千K·s  : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   停留时间 s = 长度 m / 带速 (m/min) × 60
//   热预算 千K·s = (设定温度 + 273.15) × 停留时间 / 1000
//   余量 % = min(预算−下限, 上限−预算)/(上限−下限)/2×100
// 调用示例 / usage:
//   rB := FC_DL_PvCellAnnealContactCalc(rSetTempC := 800.0, rBeltSpeedMpm := 6.5,
//           rHeatedLenM := 1.8, rBudgetMin := 3.6, rBudgetMax := 4.4,
//           rContactRho := 2.0, rTargetRho := 1.8, rRhoLimit := 3.0,
//           rDwellSec => rDw, rBudgetKS => rBk, rMarginPct => rMg,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 慢周期（5~10 s；炉温与带速都属慢变量）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  纯四则，热预算为工程惯例量（千K·s）
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvCellAnnealContactCalc : REAL
VAR_INPUT
    rSetTempC      : REAL;   // 设定温度 [C] / Set temperature [C]
    rBeltSpeedMpm  : REAL;   // 带速 [m/min] / Belt speed [m/min]
    rHeatedLenM    : REAL;   // 加热长度 [m] / Heated length [m]
    rBudgetMin     : REAL;   // 热预算下限 [kK*s] / Budget lower bound [kK*s]
    rBudgetMax     : REAL;   // 热预算上限 [kK*s] / Budget upper bound [kK*s]
    rContactRho    : REAL;   // 接触电阻率 [mOhm*cm2] / Contact resistivity [mOhm*cm2]
    rTargetRho     : REAL;   // 目标电阻率 [mOhm*cm2] / Target resistivity [mOhm*cm2]
    rRhoLimit      : REAL;   // 电阻率上限 [mOhm*cm2] / Resistivity limit [mOhm*cm2]
END_VAR
VAR_OUTPUT
    rDwellSec  : REAL;   // 停留时间 [s] / Dwell time [s]
    rBudgetKS  : REAL;   // 热预算 [kK*s] / Thermal budget [kK*s]
    rMarginPct : REAL;   // 窗口余量 [%] / Window margin [%]
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 非法 / Bad
END_VAR
VAR
    rSpan  : REAL;   // 窗口宽度 [kK*s] / Window span
    rLo    : REAL;   // 距下限 [kK*s] / Distance to lower
    rHi    : REAL;   // 距上限 [kK*s] / Distance to upper
    rNear  : REAL;   // 最近距离 [kK*s] / Nearest distance
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_K     : REAL := 273.15;   // 开尔文偏移 [K] / Kelvin offset
    DL_NEAR  : REAL := 15.0;     // 接近窗口阈值 [%] / Near-window threshold [%]
END_VAR

// 段 1｜预置
FC_DL_PvCellAnnealContactCalc := -1.0;
rDwellSec := 0.0;
rBudgetKS := 0.0;
rMarginPct := 0.0;
nLevel := 0;
bBad := FALSE;
rSpan := 0.0;
rLo := 0.0;
rHi := 0.0;
rNear := 0.0;

// 段 2｜非有限拦截
IF NOT (rSetTempC > -DL_BIG AND rSetTempC < DL_BIG)
   OR NOT (rBeltSpeedMpm > -DL_BIG AND rBeltSpeedMpm < DL_BIG)
   OR NOT (rHeatedLenM > -DL_BIG AND rHeatedLenM < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rBudgetMin > -DL_BIG AND rBudgetMin < DL_BIG)
   OR NOT (rBudgetMax > -DL_BIG AND rBudgetMax < DL_BIG)
   OR NOT (rContactRho > -DL_BIG AND rContactRho < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rTargetRho > -DL_BIG AND rTargetRho < DL_BIG)
   OR NOT (rRhoLimit > -DL_BIG AND rRhoLimit < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rBeltSpeedMpm <= DL_EPS) OR (rHeatedLenM <= DL_EPS) THEN
    bBad := TRUE;   // 停带或长度为零，停留时间发散
    nLevel := 2;
    RETURN;
END_IF;
IF (rSetTempC < 200.0) OR (rSetTempC > 1000.0) THEN
    bBad := TRUE;   // 烧结对温度越界，多为热电偶量程或单位错
    nLevel := 2;
    RETURN;
END_IF;
IF rBudgetMax <= rBudgetMin THEN
    bBad := TRUE;   // 窗口反了
    nLevel := 2;
    RETURN;
END_IF;
IF (rContactRho < 0.0) OR (rRhoLimit <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜停留时间（m ÷ m/min × 60 = s，漏乘 60 是本节最大坑）
rDwellSec := rHeatedLenM / rBeltSpeedMpm * 60.0;

// 段 5｜热预算 千K·s
rBudgetKS := (rSetTempC + DL_K) * rDwellSec / 1000.0;

// 段 6｜窗口余量（负值即越界，正值按半窗归一成百分比）
rSpan := rBudgetMax - rBudgetMin;
rLo := rBudgetKS - rBudgetMin;
rHi := rBudgetMax - rBudgetKS;
IF rLo < rHi THEN
    rNear := rLo;
ELSE
    rNear := rHi;
END_IF;
rMarginPct := rNear / (rSpan / 2.0) * 100.0;

// 段 7｜判级：欠烧与过烧方向不同，分别判（都 2 级但留诊断语义）
IF rBudgetKS < rBudgetMin THEN
    nLevel := 2;   // 欠烧：接触电阻高、FF 低
ELSIF rBudgetKS > rBudgetMax THEN
    nLevel := 2;   // 过烧：铝浆穿结、Rsh 下降、漏电上升
ELSIF rMarginPct < DL_NEAR THEN
    nLevel := 1;   // 贴窗口边界，工艺波动即越界
END_IF;

// 段 8｜接触电阻独立判（热预算合格但接触超限，说明浆料/网版或表面状态另有问题）
IF rContactRho > rRhoLimit THEN
    nLevel := 2;
ELSIF rContactRho > rTargetRho * 1.5 THEN
    IF nLevel < 1 THEN
        nLevel := 1;
    END_IF;
END_IF;

FC_DL_PvCellAnnealContactCalc := rBudgetKS;
END_FUNCTION
