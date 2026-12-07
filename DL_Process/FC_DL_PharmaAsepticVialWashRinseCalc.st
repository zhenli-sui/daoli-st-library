(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaAsepticVialWashRinseCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药·无菌灌装（洗瓶）
 * 功能 (Function)       :
 *   洗瓶机末道冲洗的"单位面积冲洗量"核算：每瓶冲洗体积 ÷ 瓶内表面积（mL/cm²），
 *   并与工艺下限比较。
 *   ① 用"每瓶毫升数"做判据是错的：大瓶与小瓶同样 5 mL，单位面积冲洗量差一倍以上，
 *      小瓶合格、大瓶其实没冲干净；
 *   ② 内表面积按"圆柱侧壁 + 瓶底"近似（瓶口与瓶颈圆弧按 0.9 折减计入侧壁），
 *      这是工程核算口径，不是几何精确值，用于趋势与放行判据足够；
 *   ③ 瓶速为 0（停机）时判 bBad 而不是除零，避免停机瞬间产生 inf 把统计污染。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EU GMP Annex 1（2022）
 *                         第 8.27 节（容器清洗与冲洗水质量）、GB/T 26373 清洗
 *                         有效性评价方法、PDA TR29 第 5 章（单位面积残留核算思路）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 尺寸单位统一 mm，流量 mL/min，瓶速 瓶/min
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rFlowMlMin   : REAL ｜ 末道冲洗水总流量（mL/min）
// [IN ] rVialRatePpm : REAL ｜ 走瓶速度（瓶/min），必须 >0
// [IN ] rVialDiaMm   : REAL ｜ 瓶身内径（mm）8..80
// [IN ] rVialHeightMm: REAL ｜ 瓶内腔高（mm）20..200
// [IN ] rMinMlPerCm2 : REAL ｜ 工艺下限（mL/cm²），常规 0.05~0.2，按品种验证值填
// [OUT] rVolPerVial  : REAL ｜ 每瓶冲洗体积（mL）
// [OUT] rAreaCm2     : REAL ｜ 瓶内表面积（cm²）
// [OUT] rMlPerCm2    : REAL ｜ 单位面积冲洗量（mL/cm²）
// [OUT] bAdequate    : BOOL ｜ 是否达下限
// [OUT] bBad         : BOOL ｜ 瓶速为 0 / 尺寸越界
// [RET] 成功         : BOOL
// 计算口径 / formula: V = Q/RATE；A(cm²) = (π·d·h·0.9 + π·d²/4)/100；q = V/A
// 调用示例 / usage:
//   bOk := FC_DL_PharmaAsepticVialWashRinseCalc(rFlowMlMin := 1200.0, rVialRatePpm := 300.0,
//            rVialDiaMm := 24.0, rVialHeightMm := 50.0, rMinMlPerCm2 := 0.08,
//            rVolPerVial => rV, rAreaCm2 => rA, rMlPerCm2 => rQ, bAdequate => bOkQ, bBad => bB);
// 扫描周期 / scan:  每 200 ms 或每瓶触发一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；兼容各平台 REAL 实现
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaAsepticVialWashRinseCalc : BOOL
VAR_INPUT
    rFlowMlMin    : REAL;   // 冲洗流量 / Rinse flow
    rVialRatePpm  : REAL;   // 瓶速 / Vials per minute
    rVialDiaMm    : REAL;   // 内径 / Inner diameter
    rVialHeightMm : REAL;   // 内腔高 / Inner height
    rMinMlPerCm2  : REAL;   // 工艺下限 / Process lower limit
END_VAR
VAR_OUTPUT
    rVolPerVial   : REAL;   // 每瓶体积 / Volume per vial
    rAreaCm2      : REAL;   // 表面积 / Inner area
    rMlPerCm2     : REAL;   // 单位面积量 / Volume per area
    bAdequate     : BOOL;   // 达标 / Adequate
    bBad          : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rAreaMm2      : REAL;   // 面积 mm² / Area in mm2
END_VAR
VAR CONSTANT
    DL_PI       : REAL := 3.141593;  // 圆周率 / Pi
    DL_SIDE_K   : REAL := 0.9;       // 侧壁折减 / Side wall factor
    DL_DIA_MIN  : REAL := 8.0;       // 内径下限 / Min diameter
    DL_DIA_MAX  : REAL := 80.0;      // 内径上限 / Max diameter
    DL_H_MIN    : REAL := 20.0;      // 高度下限 / Min height
    DL_H_MAX    : REAL := 200.0;     // 高度上限 / Max height
END_VAR

FC_DL_PharmaAsepticVialWashRinseCalc := FALSE;
rVolPerVial := 0.0; rAreaCm2 := 0.0; rMlPerCm2 := 0.0;
bAdequate := FALSE; bBad := FALSE;

// 段 1｜入参校验：瓶速 0 = 停机，除零必须先拦
IF rVialRatePpm <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rVialDiaMm < DL_DIA_MIN) OR (rVialDiaMm > DL_DIA_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rVialHeightMm < DL_H_MIN) OR (rVialHeightMm > DL_H_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rFlowMlMin <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜每瓶冲洗体积
rVolPerVial := rFlowMlMin / rVialRatePpm;

// 段 3｜内表面积（侧壁 ×0.9 + 瓶底），mm² → cm²
rAreaMm2 := DL_PI * rVialDiaMm * rVialHeightMm * DL_SIDE_K
          + DL_PI * rVialDiaMm * rVialDiaMm / 4.0;
rAreaCm2 := rAreaMm2 / 100.0;

// 段 4｜单位面积冲洗量与判据（面积理论上恒 >0，仍加保护）
IF rAreaCm2 <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
rMlPerCm2 := rVolPerVial / rAreaCm2;
bAdequate := (rMlPerCm2 >= rMinMlPerCm2);

FC_DL_PharmaAsepticVialWashRinseCalc := TRUE;
END_FUNCTION
