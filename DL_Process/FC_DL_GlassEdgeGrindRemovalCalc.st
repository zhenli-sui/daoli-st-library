(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassEdgeGrindRemovalCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·玻璃深加工（磨边）
 * 功能 (Function)       : 磨边工位双核算：① 单边去除量是否落在工艺窗口（太少留崩边微裂，
 *                         太多浪费且磨轮负载高）；② 磨轮剩余径向余量折算还可磨多少片。
 *                         磨轮寿命按**半径**算不按直径算：直径从 200 磨到 180 只消耗
 *                         10mm 半径，若按直径 20mm 去除算寿命会整整多算一倍。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 15763.2 边部处理要求与
 *                         金刚石磨轮消耗定额（径向磨损/片）；寿命折算与双窗口判定独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；TRUNC 为标准函数。
 * 接口约定 (Contract)   : 直径/去除量 mm，磨损 mm/片，片数 片。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rWheelDiaMm   : REAL ｜ 磨轮当前直径 mm
// [IN   ] rDiaMinMm     : REAL ｜ 磨轮报废直径 mm
// [IN   ] rWearPerPiece : REAL ｜ 每片径向磨损 mm/片
// [IN   ] rEdgeRemoveMm : REAL ｜ 实测单边去除量 mm
// [IN   ] rEdgeTargetMm : REAL ｜ 单边去除目标 mm
// [IN   ] rEdgeTolMm    : REAL ｜ 去除量允差 mm
// [OUT  ] nPiecesLeft   : DINT ｜ 剩余可磨片数 片
// [OUT  ] rRemainRmm    : REAL ｜ 剩余可用半径 mm
// [OUT  ] rDevMm        : REAL ｜ 去除量偏差 mm（正=偏多）
// [OUT  ] nLevel        : INT  ｜ 0 正常 1 磨轮将尽 2 去除量超差或磨轮报废
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 剩余片数      : REAL ｜ 片，非法时返回 -1.0
// 计算口径 / formula: 剩余半径=(D−Dmin)/2；片数=TRUNC(剩余半径/每片磨损)；偏差=实测−目标
// 调用示例 / usage:
//   rN := FC_DL_GlassEdgeGrindRemovalCalc(rWheelDiaMm := 186.0, rDiaMinMm := 180.0,
//           rWearPerPiece := 0.02, rEdgeRemoveMm := 0.52, rEdgeTargetMm := 0.50,
//           rEdgeTolMm := 0.10, nPiecesLeft => nPc, rRemainRmm => rR,
//           rDevMm => rDv, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每班首件与换轮后各核一次；运行中只做片数递减）
// 运行环境 / env:   IEC 61131-3 标准 ST；直线磨边机口径，异形磨边须另配轨迹件
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GlassEdgeGrindRemovalCalc : REAL
VAR_INPUT
    rWheelDiaMm   : REAL;   // 磨轮直径 [mm] / Wheel diameter [mm]
    rDiaMinMm     : REAL;   // 报废直径 [mm] / Scrap diameter [mm]
    rWearPerPiece : REAL;   // 每片磨损 [mm/片] / Wear per piece [mm/pc]
    rEdgeRemoveMm : REAL;   // 实测去除量 [mm] / Measured removal [mm]
    rEdgeTargetMm : REAL;   // 目标去除量 [mm] / Target removal [mm]
    rEdgeTolMm    : REAL;   // 去除允差 [mm] / Removal tolerance [mm]
END_VAR
VAR_OUTPUT
    nPiecesLeft : DINT;   // 剩余片数 [片] / Pieces left [pc]
    rRemainRmm  : REAL;   // 剩余半径 [mm] / Remaining radius [mm]
    rDevMm      : REAL;   // 去除偏差 [mm] / Removal deviation [mm]
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rAbsDev : REAL;   // 偏差绝对值 [mm] / Absolute deviation [mm]
    rPieces : REAL;   // 片数实数化 [片] / Pieces as real [-]
END_VAR
VAR CONSTANT
    DL_BIG    : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS    : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_LOW_PC : REAL := 200.0;    // 磨轮将尽阈值 [片] / Low wheel threshold [pc]
END_VAR

// 段 1｜预置
FC_DL_GlassEdgeGrindRemovalCalc := -1.0;
nPiecesLeft := 0;
rRemainRmm := 0.0;
rDevMm := 0.0;
nLevel := 0;
bBad := FALSE;
rAbsDev := 0.0;
rPieces := 0.0;

// 段 2｜非有限拦截
IF NOT (rWheelDiaMm > -DL_BIG AND rWheelDiaMm < DL_BIG)
   OR NOT (rDiaMinMm > -DL_BIG AND rDiaMinMm < DL_BIG)
   OR NOT (rWearPerPiece > -DL_BIG AND rWearPerPiece < DL_BIG)
   OR NOT (rEdgeRemoveMm > -DL_BIG AND rEdgeRemoveMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rEdgeTargetMm > -DL_BIG AND rEdgeTargetMm < DL_BIG)
   OR NOT (rEdgeTolMm > -DL_BIG AND rEdgeTolMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：磨损速率是分母；直径须大于报废直径；允差为正
IF rWearPerPiece <= DL_EPS THEN
    bBad := TRUE;   // 磨损为 0 意味着寿命无限，必是标定错
    RETURN;
END_IF;
IF (rWheelDiaMm <= rDiaMinMm) OR (rEdgeTargetMm <= 0.0) OR (rEdgeTolMm <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜寿命折算（按半径，半径余量 = 直径差的一半）
rRemainRmm := (rWheelDiaMm - rDiaMinMm) / 2.0;
rPieces := TRUNC(rRemainRmm / rWearPerPiece);
nPiecesLeft := REAL_TO_DINT(rPieces);

// 段 5｜去除量偏差
rDevMm := rEdgeRemoveMm - rEdgeTargetMm;
rAbsDev := rDevMm;
IF rAbsDev < 0.0 THEN
    rAbsDev := 0.0 - rAbsDev;
END_IF;

// 段 6｜分级：去除量超差优先（直接产出废品），其次磨轮将尽
IF rAbsDev > rEdgeTolMm THEN
    nLevel := 2;
ELSIF rPieces < DL_LOW_PC THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_GlassEdgeGrindRemovalCalc := rPieces;
END_FUNCTION
