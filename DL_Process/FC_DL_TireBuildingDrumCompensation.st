(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TireBuildingDrumCompensation
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·轮胎（成型鼓补偿）
 * 功能 (Function)       : 成型鼓周长补偿与搭接量核算。带束层/帘布在鼓上按拉伸率贴合，
 *                         贴合长度 = 鼓周长·(1+拉伸率)，补偿量即拉伸带来的伸长；再与
 *                         料宽比较得搭接量。拉伸率给错会造成接头搭接过量（局部超厚、
 *                         硫化后径向跳动）或欠搭接（接头开裂），故按搭接窗口配对判定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《橡胶工业手册》第四分册成型章
 *                         鼓面贴合与搭接量定义、GB/T 4501 轮胎外缘尺寸测量方法；
 *                         独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；PI 用字面常量。
 * 接口约定 (Contract)   : 直径与料宽 mm，拉伸率百分数；搭接量 mm（负=欠搭接）。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rDrumDiaMm   : REAL ｜ 成型鼓直径 mm
// [IN   ] rStretchPct  : REAL ｜ 贴合拉伸率 %
// [IN   ] rStripWidthMm: REAL ｜ 带束层料宽 mm
// [IN   ] rTargetLapMm : REAL ｜ 目标搭接量 mm
// [IN   ] rLapTolMm    : REAL ｜ 搭接允差 mm
// [OUT  ] rDrumCircMm  : REAL ｜ 鼓周长 mm
// [OUT  ] rFitLenMm    : REAL ｜ 拉伸后贴合长度 mm
// [OUT  ] rCompMm      : REAL ｜ 周长补偿量 mm
// [OUT  ] rLapMm       : REAL ｜ 搭接量 mm
// [OUT  ] nLevel       : INT  ｜ 0 正常 1 预警 2 欠搭接或过搭接
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 搭接量      : REAL ｜ mm，非法时返回 -1.0
// 计算口径 / formula: 周长=π·D；贴合=周长·(1+拉伸)；补偿=贴合−周长；搭接=料宽−贴合
// 调用示例 / usage:
//   rL := FC_DL_TireBuildingDrumCompensation(rDrumDiaMm := 620.0, rStretchPct := 1.8,
//           rStripWidthMm := 1995.0, rTargetLapMm := 20.0, rLapTolMm := 5.0,
//           rDrumCircMm => rC, rFitLenMm => rF, rCompMm => rCm, rLapMm => rL,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（换规格/换鼓径时算一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；鼓面按理想圆柱，不计鼓肩锥面与胎圈锁紧段
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TireBuildingDrumCompensation : REAL
VAR_INPUT
    rDrumDiaMm    : REAL;   // 鼓直径 [mm] / Drum diameter [mm]
    rStretchPct   : REAL;   // 拉伸率 [%] / Stretch ratio [%]
    rStripWidthMm : REAL;   // 料宽 [mm] / Strip width [mm]
    rTargetLapMm  : REAL;   // 目标搭接 [mm] / Target lap [mm]
    rLapTolMm     : REAL;   // 搭接允差 [mm] / Lap tolerance [mm]
END_VAR
VAR_OUTPUT
    rDrumCircMm   : REAL;   // 鼓周长 [mm] / Drum circumference [mm]
    rFitLenMm     : REAL;   // 贴合长度 [mm] / Fitted length [mm]
    rCompMm       : REAL;   // 补偿量 [mm] / Circumference compensation [mm]
    rLapMm        : REAL;   // 搭接量 [mm] / Lap [mm]
    nLevel        : INT;    // 等级 / Level
    bBad          : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDevMm        : REAL;   // 搭接偏差 [mm] / Lap deviation [mm]
END_VAR
VAR CONSTANT
    DL_PI  : REAL := 3.14159265;  // 圆周率 [-] / Pi [-]
    DL_BIG : REAL := 1.0E12;      // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;      // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_TireBuildingDrumCompensation := -1.0;
rDrumCircMm := 0.0;
rFitLenMm := 0.0;
rCompMm := 0.0;
rLapMm := 0.0;
nLevel := 0;
bBad := FALSE;
rDevMm := 0.0;

// 段 2｜非有限拦截
IF NOT (rDrumDiaMm > -DL_BIG AND rDrumDiaMm < DL_BIG)
   OR NOT (rStretchPct > -DL_BIG AND rStretchPct < DL_BIG)
   OR NOT (rStripWidthMm > -DL_BIG AND rStripWidthMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rTargetLapMm > -DL_BIG AND rTargetLapMm < DL_BIG)
   OR NOT (rLapTolMm > -DL_BIG AND rLapTolMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：鼓径与料宽须正；拉伸率必须在 (0,10]%（负值=压缩工况，不在本件范围）
IF rDrumDiaMm <= DL_EPS OR rStripWidthMm <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rStretchPct <= 0.0 OR rStretchPct > 10.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rTargetLapMm < 0.0 OR rLapTolMm <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜鼓周长、拉伸后贴合长度与补偿量
rDrumCircMm := DL_PI * rDrumDiaMm;
rFitLenMm := rDrumCircMm * (1.0 + (rStretchPct / 100.0));
rCompMm := rFitLenMm - rDrumCircMm;

// 段 5｜搭接量（料宽减贴合长度）
rLapMm := rStripWidthMm - rFitLenMm;
IF NOT (rLapMm > -DL_BIG AND rLapMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 6｜分级：欠搭接（负）优先报警，过搭接次之
rDevMm := rLapMm - rTargetLapMm;
IF rLapMm <= 0.0 THEN
    nLevel := 2;                      // 无搭接：接头必然开裂
ELSIF rDevMm <= -rLapTolMm THEN
    nLevel := 1;
ELSIF rDevMm >= 2.0 * rLapTolMm THEN
    nLevel := 2;                      // 过搭接：局部超厚
ELSIF rDevMm >= rLapTolMm THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_TireBuildingDrumCompensation := rLapMm;
END_FUNCTION
