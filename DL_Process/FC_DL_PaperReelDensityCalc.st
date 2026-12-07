(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperReelDensityCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（卷取紧度）
 * 功能 (Function)       : 卷取辊紧度核算。由卷重、内外径与幅宽求卷筒环形体积，再得
 *                         紧度 kg/m³，与目标比对分级。紧度过低代表卷取线压不足（松卷、
 *                         运输塌芯），过高代表线压过大（纸页压溃、内层起皱），故双侧判。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《制浆造纸手册》第七册卷取章
 *                         「紧度 = 质量 / 环形体积」与 TAPPI TIP 0404-56 卷取质量口径；
 *                         独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；PI 用字面常量。
 * 接口约定 (Contract)   : 卷重 kg，直径 m，幅宽 m；紧度 kg/m³，偏差 %。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rRollKg      : REAL ｜ 卷筒净重 kg
// [IN   ] rDiaOuterM   : REAL ｜ 卷筒外径 m
// [IN   ] rDiaCoreM    : REAL ｜ 纸芯外径 m
// [IN   ] rWidthM      : REAL ｜ 幅宽 m
// [IN   ] rTargetKgM3  : REAL ｜ 目标紧度 kg/m³
// [OUT  ] rVolM3       : REAL ｜ 卷筒环形体积 m³
// [OUT  ] rDensityKgM3 : REAL ｜ 实际紧度 kg/m³
// [OUT  ] rDevPct      : REAL ｜ 相对偏差 %
// [OUT  ] nLevel       : INT  ｜ 0 正常 1 预警 2 超限
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 紧度        : REAL ｜ kg/m³，非法时返回 -1.0
// 计算口径 / formula: V=π/4·(Do²−Dc²)·W [m³]；紧度=质量/V；偏差=(实际−目标)/目标·100
// 调用示例 / usage:
//   rD := FC_DL_PaperReelDensityCalc(rRollKg := 3200.0, rDiaOuterM := 1.35,
//           rDiaCoreM := 0.15, rWidthM := 2.5, rTargetKgM3 := 750.0,
//           rVolM3 => rV, rDensityKgM3 => rDn, rDevPct => rDev, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  事件触发（每卷下卷时算一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；π 取 3.14159265，卷筒按理想圆环处理
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperReelDensityCalc : REAL
VAR_INPUT
    rRollKg     : REAL;   // 卷筒净重 [kg] / Net roll mass [kg]
    rDiaOuterM  : REAL;   // 外径 [m] / Outer diameter [m]
    rDiaCoreM   : REAL;   // 纸芯外径 [m] / Core diameter [m]
    rWidthM     : REAL;   // 幅宽 [m] / Web width [m]
    rTargetKgM3 : REAL;   // 目标紧度 [kg/m3] / Target density [kg/m3]
END_VAR
VAR_OUTPUT
    rVolM3      : REAL;   // 体积 [m3] / Ring volume [m3]
    rDensityKgM3: REAL;   // 紧度 [kg/m3] / Roll density [kg/m3]
    rDevPct     : REAL;   // 偏差 [%] / Deviation [%]
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rOutSq      : REAL;   // 外径平方 [m2] / Outer diameter squared [m2]
    rCoreSq     : REAL;   // 内径平方 [m2] / Core diameter squared [m2]
    rAbsDev     : REAL;   // 偏差绝对值 [%] / Absolute deviation [%]
END_VAR
VAR CONSTANT
    DL_PI  : REAL := 3.14159265;  // 圆周率 [-] / Pi [-]
    DL_BIG : REAL := 1.0E12;      // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;      // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_PaperReelDensityCalc := -1.0;
rVolM3 := 0.0;
rDensityKgM3 := 0.0;
rDevPct := 0.0;
nLevel := 0;
bBad := FALSE;
rOutSq := 0.0;
rCoreSq := 0.0;
rAbsDev := 0.0;

// 段 2｜非有限拦截
IF NOT (rRollKg > -DL_BIG AND rRollKg < DL_BIG)
   OR NOT (rDiaOuterM > -DL_BIG AND rDiaOuterM < DL_BIG)
   OR NOT (rDiaCoreM > -DL_BIG AND rDiaCoreM < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rWidthM > -DL_BIG AND rWidthM < DL_BIG)
   OR NOT (rTargetKgM3 > -DL_BIG AND rTargetKgM3 < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：外径必须大于内径（否则环形截面为负），宽度与目标紧度须正
IF rRollKg <= 0.0 OR rWidthM <= DL_EPS OR rTargetKgM3 <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rDiaCoreM <= 0.0 OR rDiaOuterM <= rDiaCoreM THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜环形体积：π/4·(Do²−Dc²)·W
rOutSq := rDiaOuterM * rDiaOuterM;
rCoreSq := rDiaCoreM * rDiaCoreM;
rVolM3 := (DL_PI / 4.0) * (rOutSq - rCoreSq) * rWidthM;
IF rVolM3 <= DL_EPS THEN
    bBad := TRUE;   // 体积趋零，紧度发散
    RETURN;
END_IF;

// 段 5｜紧度与偏差
rDensityKgM3 := rRollKg / rVolM3;
rDevPct := ((rDensityKgM3 - rTargetKgM3) / rTargetKgM3) * 100.0;
rAbsDev := rDevPct;
IF rAbsDev < 0.0 THEN
    rAbsDev := -rAbsDev;
END_IF;

// 段 6｜分级 3% / 6%
IF rAbsDev >= 6.0 THEN
    nLevel := 2;
ELSIF rAbsDev >= 3.0 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PaperReelDensityCalc := rDensityKgM3;
END_FUNCTION
