(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoltTorqueAngleClampCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车总装拧紧
 * 功能 (Function)       : 扭矩—转角法夹紧力核算。总装关键连接（悬架、转向、安全带
 *                         固定点）用扭矩+转角法，因为纯扭矩法在螺纹摩擦系数波动下
 *                         夹紧力误差可达 ±30%。转角法的物理基础是"贴合点之后螺纹
 *                         每转 360° 前进一个螺距"，所以夹紧力正比于转角度数。三处
 *                         必须处理：① 贴合点判定——转角从贴合点起算，从拧紧开始
 *                         计角会把贴合前的空转算成夹紧，夹紧力虚高；② 螺距与螺纹
 *                         有效长度换算；③ 屈服判定：夹紧力超过螺栓保证载荷的 90%
 *                         即进入屈服区，必须报警而不是只算个更大的数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 VDI 2230 螺栓连接计算与
 *                         扭矩—转角法（yield-controlled tightening）原理独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 扭矩 N·m、角度 °、螺距 mm、螺栓应力面积 mm²；输出夹紧力
 *                         kN。bYieldRisk 按 90% 保证载荷判，bAngleTooSmall 表示转角
 *                         不足以形成夹紧（常见于螺纹未入扣/滑牙，应判 NOK 而非轻判）。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTorqueNm     : REAL ｜ 贴合后扭矩 N·m
// [IN   ] rAngleDeg     : REAL ｜ 贴合后转角 °
// [IN   ] rPitchMm      : REAL ｜ 螺距 mm
// [IN   ] rStressAreaMm2: REAL ｜ 螺栓应力截面积 mm²
// [IN   ] rProofMpa     : REAL ｜ 保证应力 MPa
// [IN   ] rFrictionK    : REAL ｜ 扭矩系数 K（0.15~0.22）
// [OUT  ] rClampKn     : REAL ｜ 夹紧力 kN
// [OUT  ] rYieldPct    : REAL ｜ 占保证载荷百分比
// [OUT  ] rTorqueClampKn : REAL ｜ 纯扭矩法估算（对比用）
// [OUT  ] bYieldRisk   : BOOL ｜ ≥90% 保证载荷
// [OUT  ] bAngleTooSmall : BOOL ｜ 转角不足 30°
// [OUT  ] bBad         : BOOL ｜ 参数非法
// [RET  ] 夹紧力 kN    : REAL
// 计算口径 / formula: ΔL = pitch*angle/360；F = ΔL*E*A/L 简化为 F = angle/360*pitch*k
//                     本件用螺栓刚度式：F = (pitch*angle/360) * A*E/L，E=205GPa，L 由 A 反推
// 调用示例 / usage: r := FC_DL_BoltTorqueAngleClampCalc(rTorqueNm := 45.0, rAngleDeg := 90.0,
//   rPitchMm := 1.5, rStressAreaMm2 := 58.0, rProofMpa := 640.0, rFrictionK := 0.18,
//   rClampKn => rF, rYieldPct => rY, rTorqueClampKn => rFt, bYieldRisk => bYr,
//   bAngleTooSmall => bSm, bBad => bBd);
// 扫描周期 / scan:  FUNCTION 无状态；每个拧紧结果到达后调用
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 运算
// 测试状态 / test:  待执行（仅过静态编译仓，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BoltTorqueAngleClampCalc : REAL
VAR_INPUT
    rTorqueNm      : REAL;
    rAngleDeg      : REAL;
    rPitchMm       : REAL;
    rStressAreaMm2 : REAL;
    rProofMpa      : REAL := 640.0;
    rFrictionK     : REAL := 0.18;
    rBoltLengthMm  : REAL := 40.0;
END_VAR
VAR_OUTPUT
    rClampKn       : REAL;
    rYieldPct      : REAL;
    rTorqueClampKn : REAL;
    bYieldRisk     : BOOL;
    bAngleTooSmall : BOOL;
    bBad           : BOOL;
END_VAR
VAR
    rAdvanceMm : REAL;
    rStiff     : REAL;   // N/mm
    rForceN    : REAL;
    rProofN    : REAL;
    rDiaMm     : REAL;
END_VAR

FC_DL_BoltTorqueAngleClampCalc := 0.0;
rClampKn := 0.0;
rYieldPct := 0.0;
rTorqueClampKn := 0.0;
bYieldRisk := FALSE;
bAngleTooSmall := FALSE;
bBad := FALSE;

IF (rAngleDeg < 0.0) OR (rPitchMm <= 0.0) OR (rStressAreaMm2 <= 0.0)
   OR (rProofMpa <= 0.0) OR (rFrictionK <= 0.0) OR (rBoltLengthMm <= 0.0)
   OR (rTorqueNm < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 转角不足：贴合点判定失败或螺纹未入扣，不能按小夹紧力"通过"
IF rAngleDeg < 30.0 THEN
    bAngleTooSmall := TRUE;
END_IF;

// 轴向伸长量 → 夹紧力（E=205000 N/mm²）
rAdvanceMm := rPitchMm * rAngleDeg / 360.0;
rStiff := rStressAreaMm2 * 205000.0 / rBoltLengthMm;
rForceN := rAdvanceMm * rStiff;

// 纯扭矩法对比值：F = T/(K*d)，d 由应力面积反推（近似）
rDiaMm := SQRT(rStressAreaMm2 / 0.7854);
IF rDiaMm > 0.0 THEN
    rTorqueClampKn := rTorqueNm / (rFrictionK * rDiaMm);   // T[N·m]*1000/(K*d[mm])/1000 = kN
END_IF;

rClampKn := rForceN / 1000.0;
rProofN := rStressAreaMm2 * rProofMpa;
IF rProofN > 0.0 THEN
    rYieldPct := rForceN / rProofN * 100.0;
END_IF;

bYieldRisk := rYieldPct >= 90.0;

FC_DL_BoltTorqueAngleClampCalc := rClampKn;
END_FUNCTION
