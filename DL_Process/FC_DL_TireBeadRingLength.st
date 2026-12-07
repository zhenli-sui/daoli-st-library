(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TireBeadRingLength
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·轮胎（胎圈钢丝）
 * 功能 (Function)       : 胎圈钢丝缠绕长度与用量核算。单圈按钢丝中心线直径（胎圈
 *                         内径减一个钢丝直径）取周长，乘圈数再加接头重叠得总长，乘
 *                         线密度得单胎钢丝用量。长度算短会使胎圈强度不足（胎圈爆破），
 *                         算长则搭接堆积、成型鼓合模夹料，故按用量偏差分级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《橡胶工业手册》第四分册胎圈
 *                         章钢丝圈结构与 GB/T 14450 胎圈钢丝试验口径；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；PI 用字面常量。
 * 接口约定 (Contract)   : 直径 mm，重叠 mm，线密度 g/m；总长 m，用量 g。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rRingDiaMm   : REAL ｜ 胎圈内径 mm
// [IN   ] rWireDiaMm   : REAL ｜ 钢丝直径 mm
// [IN   ] nTurns       : INT  ｜ 缠绕圈数 圈
// [IN   ] rOverlapMm   : REAL ｜ 接头重叠 mm
// [IN   ] rLinearGm    : REAL ｜ 钢丝线密度 g/m
// [IN   ] rTargetG     : REAL ｜ 目标单胎用量 g
// [OUT  ] rTurnLenMm   : REAL ｜ 单圈长度 mm
// [OUT  ] rTotalLenM   : REAL ｜ 总长 m
// [OUT  ] rWeightG     : REAL ｜ 用量 g
// [OUT  ] nLevel       : INT  ｜ 0 正常 1 预警 2 超限
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 用量        : REAL ｜ g，非法时返回 -1.0
// 计算口径 / formula: 中心线径=内径−钢丝径；单圈=π·中心线径；总长=(圈数·单圈+重叠)/1000
// 调用示例 / usage:
//   rW := FC_DL_TireBeadRingLength(rRingDiaMm := 381.0, rWireDiaMm := 1.30, nTurns := 42,
//           rOverlapMm := 35.0, rLinearGm := 10.4, rTargetG := 552.0,
//           rTurnLenMm => rL1, rTotalLenM => rTL, rWeightG => rW, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（换规格时算一次，不做周期刷新）
// 运行环境 / env:   IEC 61131-3 标准 ST；钢丝按理想圆环，不计螺旋升角带来的长度增量
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TireBeadRingLength : REAL
VAR_INPUT
    rRingDiaMm : REAL;   // 胎圈内径 [mm] / Bead ring inner diameter [mm]
    rWireDiaMm : REAL;   // 钢丝直径 [mm] / Wire diameter [mm]
    nTurns     : INT;    // 圈数 [圈] / Number of turns [-]
    rOverlapMm : REAL;   // 接头重叠 [mm] / Splice overlap [mm]
    rLinearGm  : REAL;   // 线密度 [g/m] / Linear density [g/m]
    rTargetG   : REAL;   // 目标用量 [g] / Target weight [g]
END_VAR
VAR_OUTPUT
    rTurnLenMm : REAL;   // 单圈长度 [mm] / Length per turn [mm]
    rTotalLenM : REAL;   // 总长 [m] / Total length [m]
    rWeightG   : REAL;   // 用量 [g] / Wire weight [g]
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rCenterMm  : REAL;   // 中心线直径 [mm] / Centerline diameter [mm]
    rDevPct    : REAL;   // 偏差 [%] / Deviation [%]
    rAbsDev    : REAL;   // 偏差绝对值 [%] / Absolute deviation [%]
    rTurnsR    : REAL;   // 圈数实数化 [-] / Turn count as real [-]
END_VAR
VAR CONSTANT
    DL_PI  : REAL := 3.14159265;  // 圆周率 [-] / Pi [-]
    DL_BIG : REAL := 1.0E12;      // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;      // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_TireBeadRingLength := -1.0;
rTurnLenMm := 0.0;
rTotalLenM := 0.0;
rWeightG := 0.0;
nLevel := 0;
bBad := FALSE;
rCenterMm := 0.0;
rDevPct := 0.0;
rAbsDev := 0.0;
rTurnsR := 0.0;

// 段 2｜非有限拦截
IF NOT (rRingDiaMm > -DL_BIG AND rRingDiaMm < DL_BIG)
   OR NOT (rWireDiaMm > -DL_BIG AND rWireDiaMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rOverlapMm > -DL_BIG AND rOverlapMm < DL_BIG)
   OR NOT (rLinearGm > -DL_BIG AND rLinearGm < DL_BIG)
   OR NOT (rTargetG > -DL_BIG AND rTargetG < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：内径必须大于钢丝直径（否则中心线径为负），圈数须为正
IF rRingDiaMm <= DL_EPS OR rWireDiaMm <= DL_EPS OR rLinearGm <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF nTurns <= 0 OR rTargetG <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rOverlapMm < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜中心线与单圈长度
rCenterMm := rRingDiaMm - rWireDiaMm;
IF rCenterMm <= DL_EPS THEN
    bBad := TRUE;   // 内径不大于钢丝径：几何不成立
    RETURN;
END_IF;
rTurnLenMm := DL_PI * rCenterMm;

// 段 5｜总长与用量
rTurnsR := INT_TO_REAL(nTurns);
rTotalLenM := (rTurnsR * rTurnLenMm + rOverlapMm) / 1000.0;
rWeightG := rTotalLenM * rLinearGm;
IF NOT (rWeightG > -DL_BIG AND rWeightG < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 6｜分级 2% / 5%（用量偏差直接影响胎圈刚度，窗口须窄）
rDevPct := ((rWeightG - rTargetG) / rTargetG) * 100.0;
rAbsDev := rDevPct;
IF rAbsDev < 0.0 THEN
    rAbsDev := -rAbsDev;
END_IF;
IF rAbsDev >= 5.0 THEN
    nLevel := 2;
ELSIF rAbsDev >= 2.0 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_TireBeadRingLength := rWeightG;
END_FUNCTION
