(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperCaliperFromReel
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（卡尺法厚度）
 * 功能 (Function)       : 由整卷几何反算单层厚度与松厚度。卷筒层数按平均周长折算，
 *                         半径差除以层数得单层厚度（µm）；再以厚度/定量得松厚度
 *                         （cm³/g）。松厚度是纸页手感与印刷压缩性的主指标，卷取端
 *                         无在线卡尺时用本法做批级核算。仅适用卷绕均匀的成品卷。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 451.3 纸与纸板厚度测定
 *                         （卡尺法）与《制浆造纸手册》第七册松厚度定义；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；PI 用字面常量。
 * 接口约定 (Contract)   : 直径与长度 m，定量 g/m²；厚度 µm，松厚度 cm³/g。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rDiaOuterM  : REAL ｜ 卷筒外径 m
// [IN   ] rDiaCoreM   : REAL ｜ 纸芯外径 m
// [IN   ] rLengthM    : REAL ｜ 卷长 m
// [IN   ] rBasisGm2   : REAL ｜ 定量 g/m²
// [IN   ] rTargetUm   : REAL ｜ 目标厚度 µm
// [OUT  ] rLayers     : REAL ｜ 折算层数 层
// [OUT  ] rCaliperUm  : REAL ｜ 单层厚度 µm
// [OUT  ] rBulkCm3G   : REAL ｜ 松厚度 cm³/g
// [OUT  ] nLevel      : INT  ｜ 0 正常 1 预警 2 超限
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 厚度       : REAL ｜ µm，非法时返回 -1.0
// 计算口径 / formula: Dm=(Do+Dc)/2；层数=L/(π·Dm)；厚度=(Do−Dc)/2/层数·1e6 [µm]；
//                     松厚度=厚度/定量 [cm³/g]（µm÷(g/m²) 即 cm³/g）
// 调用示例 / usage:
//   rT := FC_DL_PaperCaliperFromReel(rDiaOuterM := 1.35, rDiaCoreM := 0.15,
//           rLengthM := 9800.0, rBasisGm2 := 80.0, rTargetUm := 104.0,
//           rLayers => rLy, rCaliperUm => rT, rBulkCm3G => rBk, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  事件触发（每卷下卷时算一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；层数按平均周长折算，卷绕不均时偏差偏大
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperCaliperFromReel : REAL
VAR_INPUT
    rDiaOuterM : REAL;   // 外径 [m] / Outer diameter [m]
    rDiaCoreM  : REAL;   // 纸芯外径 [m] / Core diameter [m]
    rLengthM   : REAL;   // 卷长 [m] / Roll length [m]
    rBasisGm2  : REAL;   // 定量 [g/m2] / Basis weight [g/m2]
    rTargetUm  : REAL;   // 目标厚度 [um] / Target caliper [um]
END_VAR
VAR_OUTPUT
    rLayers    : REAL;   // 层数 [层] / Wound layers [-]
    rCaliperUm : REAL;   // 厚度 [um] / Caliper [um]
    rBulkCm3G  : REAL;   // 松厚度 [cm3/g] / Bulk [cm3/g]
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDiaMeanM  : REAL;   // 平均直径 [m] / Mean diameter [m]
    rCircM     : REAL;   // 平均周长 [m] / Mean circumference [m]
    rRadialM   : REAL;   // 径向厚度 [m] / Radial build-up [m]
    rDevPct    : REAL;   // 偏差 [%] / Deviation [%]
    rAbsDev    : REAL;   // 偏差绝对值 [%] / Absolute deviation [%]
END_VAR
VAR CONSTANT
    DL_PI  : REAL := 3.14159265;  // 圆周率 [-] / Pi [-]
    DL_BIG : REAL := 1.0E12;      // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;      // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_PaperCaliperFromReel := -1.0;
rLayers := 0.0;
rCaliperUm := 0.0;
rBulkCm3G := 0.0;
nLevel := 0;
bBad := FALSE;
rDiaMeanM := 0.0;
rCircM := 0.0;
rRadialM := 0.0;
rDevPct := 0.0;
rAbsDev := 0.0;

// 段 2｜非有限拦截
IF NOT (rDiaOuterM > -DL_BIG AND rDiaOuterM < DL_BIG)
   OR NOT (rDiaCoreM > -DL_BIG AND rDiaCoreM < DL_BIG)
   OR NOT (rLengthM > -DL_BIG AND rLengthM < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rBasisGm2 > -DL_BIG AND rBasisGm2 < DL_BIG)
   OR NOT (rTargetUm > -DL_BIG AND rTargetUm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：几何关系必须成立，定量作分母须正
IF rLengthM <= DL_EPS OR rBasisGm2 <= DL_EPS OR rTargetUm <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rDiaCoreM <= 0.0 OR rDiaOuterM <= rDiaCoreM THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜层数：按平均周长折算
rDiaMeanM := (rDiaOuterM + rDiaCoreM) / 2.0;
rCircM := DL_PI * rDiaMeanM;
rLayers := rLengthM / rCircM;
IF rLayers < 1.0 THEN
    bBad := TRUE;   // 折算层数不足一层：长度与外径不匹配（多为单位错，m 当 mm）
    RETURN;
END_IF;

// 段 5｜单层厚度：径向厚度 ÷ 层数，m → µm
rRadialM := (rDiaOuterM - rDiaCoreM) / 2.0;
rCaliperUm := (rRadialM / rLayers) * 1.0E6;
IF rCaliperUm <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 6｜松厚度：µm ÷ (g/m²) 数值上即 cm³/g
rBulkCm3G := rCaliperUm / rBasisGm2;

// 段 7｜分级 5% / 10%
rDevPct := ((rCaliperUm - rTargetUm) / rTargetUm) * 100.0;
rAbsDev := rDevPct;
IF rAbsDev < 0.0 THEN
    rAbsDev := -rAbsDev;
END_IF;
IF rAbsDev >= 10.0 THEN
    nLevel := 2;
ELSIF rAbsDev >= 5.0 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PaperCaliperFromReel := rCaliperUm;
END_FUNCTION
