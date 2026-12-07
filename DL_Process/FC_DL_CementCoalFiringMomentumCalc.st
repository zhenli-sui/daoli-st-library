(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementCoalFiringMomentumCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥窑（喷煤火焰）
 * 功能 (Function)       : 喷煤管火焰动量与一次风比例核算。煤粉燃烧速率取决于煤粒与
 *                         热风的**相对动量**而非单纯风速：动量不足则火焰软、黑火头长、
 *                         煤粉落到料床上不完全燃烧（CO 升高、还原气氛伤窑皮）；动量过大
 *                         则火焰冲顶、烧成带后移、砖面过热。故本件同时给喷口风速、
 *                         动量通量 ρv² 与一次风占比三个量——只看风速会漏掉风量变化
 *                         （同样风速，小喷口风量少，动量并不相同）。
 *                         一次风比例不宜过高：一次风是常温风，占比每高 1 个点，
 *                         热耗与 NOx 都上升，故同时给占比分级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《水泥回转窑》燃烧器与火焰调节章、
 *                         GB/T 26281 热平衡（一次风占比）；动量通量与三量联动判级为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 煤粉 t/h，风量 Nm³/h，喷口直径 mm，动量 Pa。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCoalTph    : REAL ｜ 喂煤量 t/h
// [IN   ] rPrimNm3h   : REAL ｜ 一次风量 Nm³/h（含输送风）
// [IN   ] rTotalNm3h  : REAL ｜ 总风量 Nm³/h（一次+二次+三次）
// [IN   ] rNozzleDiaMm: REAL ｜ 喷口当量直径 mm
// [OUT  ] rVelMs      : REAL ｜ 喷口风速 m/s
// [OUT  ] rMomPa      : REAL ｜ 动量通量 ρv² Pa
// [OUT  ] rPrimPct    : REAL ｜ 一次风占比 %
// [OUT  ] rCoalAirRatio: REAL ｜ 煤风比 kg煤/Nm³一次风
// [OUT  ] nLevel      : INT  ｜ 0 正常 1 边缘 2 越界
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 动量通量    : REAL ｜ Pa，非法时返回 -1.0
// 计算口径 / formula: v=(Q/3600)/(πD²/4)；动量=ρ·v²（ρ 取标况 1.293）；占比=一次/总
// 调用示例 / usage:
//   rG := FC_DL_CementCoalFiringMomentumCalc(rCoalTph := 12.0, rPrimNm3h := 9000.0,
//           rTotalNm3h := 78000.0, rNozzleDiaMm := 320.0, rVelMs => rV, rMomPa => rG,
//           rPrimPct => rP, rCoalAirRatio => rR, nLevel => nLv, bBad => bB);
// 扫描周期 / 慢周期（5~10 s；风量测点本身有脉动，建议做 10 s 滑动平均后调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；单喷口口径，多通道燃烧器按通道分别调用
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementCoalFiringMomentumCalc : REAL
VAR_INPUT
    rCoalTph     : REAL;   // 喂煤量 [t/h] / Coal feed [t/h]
    rPrimNm3h    : REAL;   // 一次风量 [Nm3/h] / Primary air [Nm3/h]
    rTotalNm3h   : REAL;   // 总风量 [Nm3/h] / Total air [Nm3/h]
    rNozzleDiaMm : REAL;   // 喷口直径 [mm] / Nozzle diameter [mm]
END_VAR
VAR_OUTPUT
    rVelMs       : REAL;   // 喷口风速 [m/s] / Nozzle velocity [m/s]
    rMomPa       : REAL;   // 动量通量 [Pa] / Momentum flux [Pa]
    rPrimPct     : REAL;   // 一次风占比 [%] / Primary air share [%]
    rCoalAirRatio: REAL;   // 煤风比 [kg/Nm3] / Coal to air ratio [kg/Nm3]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rAreaM2 : REAL;   // 喷口面积 [m2] / Nozzle area [m2]
    rDiaM   : REAL;   // 直径 [m] / Diameter [m]
    rFlowM3s: REAL;   // 体积流量 [m3/s] / Volumetric flow [m3/s]
    rCoalKgS: REAL;   // 煤粉流量 [kg/s] / Coal mass flow [kg/s]
END_VAR
VAR CONSTANT
    DL_BIG     : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS     : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_PI      : REAL := 3.14159265; // 圆周率 [-] / Pi
    DL_RHO     : REAL := 1.293;    // 标况空气密度 [kg/Nm3] / Air density
    DL_V_LO    : REAL := 20.0;     // 风速下限 [m/s] / Velocity floor
    DL_V_HI    : REAL := 45.0;     // 风速上限 [m/s] / Velocity ceiling
    DL_P_LO    : REAL := 6.0;      // 一次风占比下限 [%] / Primary share floor
    DL_P_HI    : REAL := 20.0;     // 一次风占比上限 [%] / Primary share ceiling
    DL_P_OKLO  : REAL := 8.0;      // 占比正常下限 [%] / Normal share lower
    DL_P_OKHI  : REAL := 15.0;     // 占比正常上限 [%] / Normal share upper
END_VAR

// 段 1｜预置
FC_DL_CementCoalFiringMomentumCalc := -1.0;
rVelMs := 0.0;
rMomPa := 0.0;
rPrimPct := 0.0;
rCoalAirRatio := 0.0;
nLevel := 0;
bBad := FALSE;
rAreaM2 := 0.0;
rDiaM := 0.0;
rFlowM3s := 0.0;
rCoalKgS := 0.0;

// 段 2｜非有限拦截
IF NOT (rCoalTph > -DL_BIG AND rCoalTph < DL_BIG)
   OR NOT (rPrimNm3h > -DL_BIG AND rPrimNm3h < DL_BIG)
   OR NOT (rTotalNm3h > -DL_BIG AND rTotalNm3h < DL_BIG)
   OR NOT (rNozzleDiaMm > -DL_BIG AND rNozzleDiaMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：一次风为分母、直径为平方项；总风量须不小于一次风
IF (rPrimNm3h <= DL_EPS) OR (rNozzleDiaMm <= DL_EPS) OR (rCoalTph < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rTotalNm3h < rPrimNm3h THEN
    bBad := TRUE;   // 一次风大于总风，测点配置必错
    RETURN;
END_IF;

// 段 4｜喷口风速（mm→m，Nm3/h→m3/s）
rDiaM := rNozzleDiaMm / 1000.0;
rAreaM2 := DL_PI * rDiaM * rDiaM / 4.0;
IF rAreaM2 <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
rFlowM3s := rPrimNm3h / 3600.0;
rVelMs := rFlowM3s / rAreaM2;

// 段 5｜动量通量与煤风比
rMomPa := DL_RHO * rVelMs * rVelMs;
rCoalKgS := rCoalTph * 1000.0 / 3600.0;
rCoalAirRatio := rCoalKgS / rFlowM3s;   // kg/s ÷ m3/s = kg/m3

// 段 6｜一次风占比
rPrimPct := rPrimNm3h / rTotalNm3h * 100.0;

// 段 7｜分级：风速与占比双约束，任一越界即 2
IF (rVelMs < DL_V_LO) OR (rVelMs > DL_V_HI) THEN
    nLevel := 2;
ELSIF (rPrimPct < DL_P_LO) OR (rPrimPct > DL_P_HI) THEN
    nLevel := 2;
ELSIF (rPrimPct < DL_P_OKLO) OR (rPrimPct > DL_P_OKHI) THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_CementCoalFiringMomentumCalc := rMomPa;
END_FUNCTION
