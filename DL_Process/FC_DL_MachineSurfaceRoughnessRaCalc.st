(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MachineSurfaceRoughnessRaCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（磨削与精度）
 * 功能 (Function)       :
 *                         车削理论表面粗糙度（残留面积法）。Ra 由「每转进给量的平方 ÷（32 × 刀尖圆弧半径）」
 *                         决定，Rz 则是同式的 8 倍关系；这是几何下限，实际值只会更差，因此它适合做「参数能不能
 *                         达到图纸要求」的前置筛选：一辆 0.2 mm/r、R0.4 的刀，理论 Ra 就有 3.1 µm，再好的机床也
 *                         磨不出 Ra 0.8。现场常见错误是把进给的单位当成 mm/min 直接代入，结果算小 60 倍，
 *                         于是「理论合格、实测超差」永远对不上。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         ISO 4287 表面粗糙度参数 Ra/Rz 定义、车削残留面积高度理论式 h = f²/(8·rε)；
 *                         以 32·rε 求 Ra 为工程近似（残留面积均值的常用估算），系数标定留 rRaFactor。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         标准数学函数，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 进给 mm/r，刀尖圆弧 mm，粗糙度 µm。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rFeedMmRev    : REAL ｜ 每转进给 f mm/r（不是 mm/min）
// [IN   ] rNoseRadiusMm : REAL ｜ 刀尖圆弧半径 rε mm
// [IN   ] rRaFactor     : REAL ｜ 工艺修正系数（1.0~1.5，含刃口复制与积屑瘤）
// [IN   ] rRaTolUm      : REAL ｜ 图纸 Ra 上限 µm
// [OUT  ] rRaUm        : REAL ｜ 理论 Ra µm
// [OUT  ] rRzUm        : REAL ｜ 理论 Rz µm
// [OUT  ] rRmaxUm      : REAL ｜ 残留峰高 µm
// [OUT  ] nLevel       : INT  ｜ 0 可达 1 临界 2 理论即不可达
// [OUT  ] bBad         : BOOL ｜ 入参非法
// 计算口径 / formula:
//   Ra = f² / (32 × rε) × 1000 × 修正系数  [µm]（f、rε 以 mm 计，×1000 折 µm）
//   Rz = f² / (8 × rε) × 1000 × 修正系数  [µm]（Rz 约为 Ra 的 4 倍）
//   残留峰高 = f² / (8 × rε) × 1000  [µm]（不含修正，纯几何）
//   判级：Ra > 公差 → 2；Ra > 0.8 × 公差 → 1
// 调用示例 / usage:
//   rRa := FC_DL_MachineSurfaceRoughnessRaCalc(rFeedMmRev := 0.2, rNoseRadiusMm := 0.4,
//           rRaFactor := 1.1, rRaTolUm := 3.2, rRaUm => rRa, rRzUm => rRz,
//           rRmaxUm => rRm, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（工艺参数下发前校核）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 REAL 有效位约 7 位，微米级量值比较须留余量，不用等号判
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MachineSurfaceRoughnessRaCalc : REAL
VAR_INPUT
    rFeedMmRev    : REAL;   // 每转进给 [mm/r] / Feed per rev
    rNoseRadiusMm : REAL;   // 刀尖圆弧半径 [mm] / Nose radius
    rRaFactor     : REAL;   // 工艺修正系数 [-] / Process factor
    rRaTolUm      : REAL;   // Ra 上限 [um] / Ra limit
END_VAR
VAR_OUTPUT
    rRaUm  : REAL;   // 理论 Ra [um] / Theoretical Ra
    rRzUm  : REAL;   // 理论 Rz [um] / Theoretical Rz
    rRmaxUm : REAL;  // 残留峰高 [um] / Peak height
    nLevel : INT;    // 等级 / Level
    bBad   : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_UM   : REAL := 1000.0;   // mm 折 um [-] / mm to um
    DL_RA   : REAL := 32.0;     // Ra 系数 [-] / Ra denominator
    DL_RZ   : REAL := 8.0;      // Rz 系数 [-] / Rz denominator
    DL_NEAR : REAL := 0.8;      // 接近带 [-] / Near band
END_VAR
VAR
    rFF : REAL;   // 进给平方 [mm2] / Feed squared
END_VAR

// 段 1｜预置
FC_DL_MachineSurfaceRoughnessRaCalc := -1.0;
rRaUm := 0.0;
rRzUm := 0.0;
rRmaxUm := 0.0;
nLevel := 0;
bBad := FALSE;
rFF := 0.0;

// 段 2｜非有限拦截
IF NOT (rFeedMmRev > -DL_BIG AND rFeedMmRev < DL_BIG)
   OR NOT (rNoseRadiusMm > -DL_BIG AND rNoseRadiusMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rRaFactor > -DL_BIG AND rRaFactor < DL_BIG)
   OR NOT (rRaTolUm > -DL_BIG AND rRaTolUm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸（圆弧半径为零即理论值发散；修正系数不得小于 1，否则等于假设比几何还光）
IF (rFeedMmRev <= 0.0) OR (rNoseRadiusMm <= 0.0) OR (rRaTolUm <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rRaFactor < 1.0 THEN
    bBad := TRUE;    // 几何下限不可突破，小于 1 属误用
    RETURN;
END_IF;

// 段 4｜残留面积几何量
rFF := rFeedMmRev * rFeedMmRev;
rRmaxUm := rFF / (DL_RZ * rNoseRadiusMm) * DL_UM;

// 段 5｜Ra / Rz（各乘修正系数，峰高不含修正）
rRaUm := rFF / (DL_RA * rNoseRadiusMm) * DL_UM * rRaFactor;
rRzUm := rFF / (DL_RZ * rNoseRadiusMm) * DL_UM * rRaFactor;

// 段 6｜判级
IF rRaUm > rRaTolUm THEN
    nLevel := 2;    // 理论上就达不到：换小进给或大圆弧
ELSIF rRaUm > DL_NEAR * rRaTolUm THEN
    nLevel := 1;
END_IF;

FC_DL_MachineSurfaceRoughnessRaCalc := rRaUm;
END_FUNCTION
