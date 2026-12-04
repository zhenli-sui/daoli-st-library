(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaAsepticFillingDoseCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药·无菌灌装（灌装剂量）
 * 功能 (Function)       :
 *   柱塞泵/蠕动泵灌装剂量核算：V = (π/4)·d²·s − V_residual，把"行程"换算成实际入瓶
 *   体积，并给出是否落在装量公差内。
 *   ① 针内径必须用**内径**而不是标称外径：0.1 mm 的差在 3 mm 针上就是 7% 体积差；
 *   ② 残留项不能省：末滴挂壁对 1 mL 装量是 1~2%，对小剂量（0.2 mL）可达 5%，
 *      不放行时正好卡在公差边缘；
 *   ③ 单位闭环：d(mm) × s(mm) = mm³ = µL，全程不做 mL 与 µL 混算，避免 1000 倍错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《中国药典》2020 版四部通则
 *                         0102（注射剂装量检查法与允许偏差）、EU GMP Annex 1
 *                         第 8.51 节（装量控制）、PDA TR26 第 6 章（灌装系统精度）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 长度 mm、体积 µL；rTolPct 为相对公差百分数（如 3.0 表 ±3%）
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rNeedleIdMm : REAL ｜ 灌装针内径（mm）0.5..8.0
// [IN ] rStrokeMm   : REAL ｜ 泵行程（mm）0..40
// [IN ] rResidualUl : REAL ｜ 单次挂壁/滴残（µL）0..50
// [IN ] rTargetUl   : REAL ｜ 目标装量（µL）>0
// [IN ] rTolPct     : REAL ｜ 相对公差（%）0..20
// [OUT] rGrossUl    : REAL ｜ 行程排出体积（µL）
// [OUT] rNetUl      : REAL ｜ 实际入瓶体积（µL，已扣残留）
// [OUT] rDevPct     : REAL ｜ 相对偏差（%），正为超装
// [OUT] bInTol      : BOOL ｜ 是否在公差内
// [OUT] bBad        : BOOL ｜ 入参越界 / 目标装量非正
// [RET] 成功        : BOOL
// 计算口径 / formula: GROSS = π/4 · d² · s；NET = GROSS − RESIDUAL；DEV% = (NET−TGT)/TGT×100
// 调用示例 / usage:
//   bOk := FC_DL_PharmaAsepticFillingDoseCalc(rNeedleIdMm := 2.0, rStrokeMm := 6.4,
//            rResidualUl := 4.0, rTargetUl := 20000.0, rTolPct := 3.0,
//            rGrossUl => rG, rNetUl => rN, rDevPct => rD, bInTol => bT, bBad => bB);
// 扫描周期 / scan:  每瓶灌装前算一次设定值、灌装后算一次实际值；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；REAL 精度足够（µL 级）
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaAsepticFillingDoseCalc : BOOL
VAR_INPUT
    rNeedleIdMm : REAL;   // 针内径 / Needle inner diameter
    rStrokeMm   : REAL;   // 行程 / Stroke
    rResidualUl : REAL;   // 残留 / Residual
    rTargetUl   : REAL;   // 目标装量 / Target dose
    rTolPct     : REAL;   // 公差 / Tolerance percent
END_VAR
VAR_OUTPUT
    rGrossUl    : REAL;   // 排出体积 / Gross volume
    rNetUl      : REAL;   // 入瓶体积 / Net volume
    rDevPct     : REAL;   // 偏差 / Deviation percent
    bInTol      : BOOL;   // 公差内 / In tolerance
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rAreaMm2    : REAL;   // 针截面积 / Needle area
    rTolUl      : REAL;   // 公差绝对值 / Absolute tolerance
END_VAR
VAR CONSTANT
    DL_PI       : REAL := 3.141593;  // 圆周率 / Pi
    DL_D_MIN    : REAL := 0.5;       // 内径下限 / Min diameter
    DL_D_MAX    : REAL := 8.0;       // 内径上限 / Max diameter
    DL_S_MAX    : REAL := 40.0;      // 行程上限 / Max stroke
    DL_R_MAX    : REAL := 50.0;      // 残留上限 / Max residual
END_VAR

FC_DL_PharmaAsepticFillingDoseCalc := FALSE;
rGrossUl := 0.0; rNetUl := 0.0; rDevPct := 0.0;
bInTol := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (rNeedleIdMm < DL_D_MIN) OR (rNeedleIdMm > DL_D_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rStrokeMm < 0.0) OR (rStrokeMm > DL_S_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rResidualUl < 0.0) OR (rResidualUl > DL_R_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rTargetUl <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜排出体积 = 截面积 × 行程（mm³ = µL）
rAreaMm2 := DL_PI * rNeedleIdMm * rNeedleIdMm / 4.0;
rGrossUl := rAreaMm2 * rStrokeMm;

// 段 3｜扣残留；扣成负数说明参数不自洽（残留大于排出），判坏值而非报 0
rNetUl := rGrossUl - rResidualUl;
IF rNetUl < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜偏差与公差判定
rDevPct := (rNetUl - rTargetUl) / rTargetUl * 100.0;
rTolUl := rTargetUl * rTolPct / 100.0;
bInTol := (rNetUl >= (rTargetUl - rTolUl)) AND (rNetUl <= (rTargetUl + rTolUl));

FC_DL_PharmaAsepticFillingDoseCalc := TRUE;
END_FUNCTION
