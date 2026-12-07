(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimPneumaticConveying
 * 类型 (Type)           : FB（有状态，过程对象仿真）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程模型
 * 功能 (Function)       :
 *   气力输送管段仿真：由风量与管径求输送风速，按达西—附加损失式估压降，
 *   并给出"沉积/堵管"风险判据。
 *   ① 判据不是"有风就不堵"：输送风速必须高于**沉积速度**，且随物料量与管径变化；
 *      风速够但料气比过高同样会堵，本件把料气比纳入压降与风险；
 *   ② 压降用附加损失系数 K（料气附加倍数）近似，K 随料气比线性增长，
 *      把它当常数会在高料气比时低估压降 2 倍以上；
 *   ③ 停料（固体流量 0）时不应报堵管：空吹阶段风速低是正常的，必须用
 *      "有料 + 低速"的与条件，否则清管程序会被自己的判据锁死。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《气力输送工程》（化学工业
 *                         出版社）第 3 章 悬浮速度与沉积速度、第 5 章 附加压降；
 *                         GB 50316 工业金属管道设计规范（达西式压降与摩擦系数）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 风量 m³/s、管径/管长 m、固体 kg/s、压降 kPa
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rAirM3s    : REAL ｜ 输送风量（m³/s）
// [IN ] rPipeDm    : REAL ｜ 管内径（m）0.02..1.0
// [IN ] rPipeLm    : REAL ｜ 管段长度（m）>0
// [IN ] rSolidsKgS : REAL ｜ 固体质量流量（kg/s），0 表示空吹
// [IN ] rRhoAir    : REAL ｜ 空气密度（kg/m³），常温常压约 1.2
// [IN ] rLambda    : REAL ｜ 气相摩擦系数 0.01..0.1
// [IN ] rKbase     : REAL ｜ 料气附加系数基数（无量纲）0..5
// [IN ] rVminMs    : REAL ｜ 沉积速度（m/s），由物料/管径标定
// [OUT] rVms       : REAL ｜ 输送风速（m/s）
// [OUT] rRatioKgKg : REAL ｜ 料气比（kg/kg）
// [OUT] rDpKpa     : REAL ｜ 管段压降（kPa）
// [OUT] bBlocked   : BOOL ｜ 堵管判据成立（有料 且 风速 < 沉积速度）
// [OUT] bSaltation : BOOL ｜ 沉积风险（风速 < 1.2×沉积速度）
// [OUT] bBad       : BOOL ｜ 管径/管长/密度非法
// 计算口径 / formula: v = Q/A；μ = ms/(ρa·Q)；Δp = λ(L/D)(ρa v²/2)(1 + Kbase·(1+μ))
// 调用示例 / usage:
//   fbPne(rAirM3s := 0.35, rPipeDm := 0.08, rPipeLm := 45.0, rSolidsKgS := 1.2,
//         rRhoAir := 1.2, rLambda := 0.03, rKbase := 0.8, rVminMs := 15.0);
//   IF fbPne.bBlocked THEN bPurge := TRUE; END_IF;
// 扫描周期 / scan:  200 ms~1 s；纯代数式，无积分
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；需 SQRT
//=============================================================================*)
FUNCTION_BLOCK FB_DL_SimPneumaticConveying
VAR_INPUT
    rAirM3s    : REAL;    // 风量 / Air flow
    rPipeDm    : REAL;    // 管内径 / Pipe diameter
    rPipeLm    : REAL;    // 管长 / Pipe length
    rSolidsKgS : REAL;    // 固体流量 / Solids flow
    rRhoAir    : REAL;    // 空气密度 / Air density
    rLambda    : REAL;    // 摩擦系数 / Friction factor
    rKbase     : REAL;    // 附加系数 / Additional factor
    rVminMs    : REAL;    // 沉积速度 / Saltation velocity
END_VAR
VAR_OUTPUT
    rVms       : REAL;    // 风速 / Velocity
    rRatioKgKg : REAL;    // 料气比 / Solids ratio
    rDpKpa     : REAL;    // 压降 / Pressure drop
    bBlocked   : BOOL;    // 堵管 / Blocked
    bSaltation : BOOL;    // 沉积风险 / Saltation risk
    bBad       : BOOL;    // 入参非法 / Bad input
END_VAR
VAR
    rAreaM2    : REAL;    // 截面积 / Area
    rKeff      : REAL;    // 有效附加系数 / Effective factor
    rDpPa      : REAL;    // 压降 Pa / Pressure drop
END_VAR
VAR CONSTANT
    DL_PI      : REAL := 3.141593;  // 圆周率
    DL_KPA     : REAL := 1000.0;    // Pa→kPa
    DL_SALT_K  : REAL := 1.2;       // 沉积裕量 / Saltation margin
    DL_D_MIN   : REAL := 0.02;      // 管径下限 / Min diameter
    DL_D_MAX   : REAL := 1.0;       // 管径上限 / Max diameter
END_VAR

bBad := FALSE;
bBlocked := FALSE;
bSaltation := FALSE;

// 段 1｜入参校验
IF (rPipeDm < DL_D_MIN) OR (rPipeDm > DL_D_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rPipeLm <= 0.0) OR (rRhoAir <= 0.0) OR (rLambda <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rSolidsKgS < 0.0) OR (rVminMs <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜风速（风量为 0 时风速 0，交由堵管判据表达，不判坏值——停机是合法状态）
rAreaM2 := DL_PI * rPipeDm * rPipeDm / 4.0;
IF rAirM3s <= 0.0 THEN
    rVms := 0.0;
    rRatioKgKg := 0.0;
    rDpKpa := 0.0;
    bBlocked := (rSolidsKgS > 0.0);
    RETURN;
END_IF;
rVms := rAirM3s / rAreaM2;

// 段 3｜料气比与附加压降系数
rRatioKgKg := rSolidsKgS / (rRhoAir * rAirM3s);
rKeff := rKbase * (1.0 + rRatioKgKg);

// 段 4｜达西式压降（气相 + 附加）
rDpPa := rLambda * (rPipeLm / rPipeDm) * (rRhoAir * rVms * rVms / 2.0) * (1.0 + rKeff);
rDpKpa := rDpPa / DL_KPA;

// 段 5｜判据：有料 + 低风速才判堵管；空吹低速只是沉积风险
IF rSolidsKgS > 0.0 THEN
    bBlocked := (rVms < rVminMs);
END_IF;
bSaltation := (rVms < (rVminMs * DL_SALT_K));
END_FUNCTION_BLOCK
