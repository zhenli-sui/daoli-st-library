(*==============================================================================
 * 组件名称 (Component)  : FC_DL_McFixtureClampDeflect
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（加工辅助设备与换刀/测量层）
 * 功能 (Function)       :
 *   夹紧力致工件变形估算：悬臂梁模型，变形 = F·L³/(3·E·I)，
 *   与工件公差比较得占公差比例。薄壁件"加工尺寸总差一点"常常不是刀具问题，
 *   而是夹紧力把工件压变形，松开又弹回。

 * 溯源 (Origin)         : 道莅自研 · 依据 GB/T 1800.1 极限与配合、材料力学悬臂梁挠度式 δ=FL³/(3EI)
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT/BOOL
 * 接口约定 (Contract)   : 夹紧力 N、悬伸 mm、截面宽高 mm、弹性模量 MPa、公差 mm
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rForceN   : REAL                   ｜ 单点夹紧力 [N]
// [IN  ] rOverhang : REAL                   ｜ 悬伸长度 [mm]
// [IN  ] rWidth    : REAL                   ｜ 截面宽 [mm]
// [IN  ] rHeight   : REAL                   ｜ 截面高 [mm]
// [IN  ] rEMpa     : REAL                   ｜ 弹性模量 [MPa]（钢 206000 铝 70000）
// [IN  ] rTolMm    : REAL                   ｜ 尺寸公差 [mm]
// [OUT ] rDeflMm   : REAL                   ｜ 变形量 [mm]
// [OUT ] rTolUsePct: REAL                   ｜ 占公差比例 [%]
// [OUT ] bTolSafe  : BOOL                   ｜ TRUE = 变形 < 公差 1/3
// 计算口径 / formula:
//   I = 宽 × 高³ / 12 [mm⁴] ；δ = F × L³ / (3 × E × I) [mm]（N, mm, MPa）
//   占公差 = δ / 公差 × 100 ；合格线取 33.3%（三分之一公差原则）
// 调用示例 / usage:
//   rD := FC_DL_McFixtureClampDeflect(rForceN := 3000.0, rOverhang := 60.0,
//           rWidth := 40.0, rHeight := 12.0, rEMpa := 206000.0, rTolMm := 0.05,
//           rDeflMm => rD, rTolUsePct => rP, bTolSafe => bS);
//     // I=5760 mm⁴，δ≈0.0487 mm，占公差 97% → 不安全
// 扫描周期 / scan: 工艺准备/夹具设计校核时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_McFixtureClampDeflect : REAL
VAR_INPUT
    rForceN   : REAL;   // 夹紧力 [N]
    rOverhang : REAL;   // 悬伸 [mm]
    rWidth    : REAL;   // 截面宽 [mm]
    rHeight   : REAL;   // 截面高 [mm]
    rEMpa     : REAL;   // 弹性模量 [MPa]
    rTolMm    : REAL;   // 公差 [mm]
END_VAR
VAR_OUTPUT
    rDeflMm   : REAL;   // 变形 [mm]
    rTolUsePct: REAL;   // 占公差 [%]
    bTolSafe  : BOOL;   // 安全
END_VAR
VAR CONSTANT
    DL_3    : REAL := 3.0;
    DL_12   : REAL := 12.0;
    DL_PCT  : REAL := 100.0;
    DL_SAFE : REAL := 33.3;
    DL_EPS  : REAL := 0.0001;
END_VAR
VAR
    rI : REAL;
END_VAR

rDeflMm := 0.0;
rTolUsePct := 0.0;
bTolSafe := FALSE;

// 段 1｜截面惯性矩
rI := rWidth * rHeight * rHeight * rHeight / DL_12;

// 段 2｜挠度
IF rI > DL_EPS AND rEMpa > DL_EPS THEN
    rDeflMm := rForceN * rOverhang * rOverhang * rOverhang / (DL_3 * rEMpa * rI);
END_IF;

// 段 3｜占公差
IF rTolMm > DL_EPS THEN
    rTolUsePct := rDeflMm / rTolMm * DL_PCT;
    IF rTolUsePct < DL_SAFE THEN
        bTolSafe := TRUE;
    END_IF;
END_IF;
FC_DL_McFixtureClampDeflect := rDeflMm;

END_FUNCTION
