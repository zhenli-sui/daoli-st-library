(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileDyeLiquorRatioCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织（染整）
 * 功能 (Function)       : 染色浴比核算与补液补料量。浴比 = 液量(L)/织物重(kg)，是染色重现性的
 *                         第一参数；运行中液量因蒸发、织物带出而减少、因回流水而增加，
 *                         需按净损失补软水，并按补水量等比例补加助剂（浓度不变原则）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 23976 染色浴比定义与间歇式
 *                         溢流染色机补液惯例（助剂按浓度守恒补加）；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用实数运算。
 * 接口约定 (Contract)   : 流量单位 L/h，时长 h；织物重 kg；助剂浓度 g/L。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rLiquorL     : REAL ｜ 当前液量 L
// [IN   ] rFabricKg    : REAL ｜ 织物重 kg
// [IN   ] rEvapLh      : REAL ｜ 蒸发速率 L/h
// [IN   ] rDragOutLh   : REAL ｜ 织物带出速率 L/h
// [IN   ] rReturnLh    : REAL ｜ 回流水速率 L/h
// [IN   ] rDtH         : REAL ｜ 统计时长 h
// [IN   ] rChemGpl     : REAL ｜ 助剂目标浓度 g/L
// [IN   ] rTargetRatio : REAL ｜ 目标浴比 L/kg
// [OUT  ] rRatio       : REAL ｜ 当前浴比 L/kg
// [OUT  ] rNetLossL    : REAL ｜ 净损失 L（负=净增）
// [OUT  ] rMakeupL     : REAL ｜ 建议补水 L（仅净损失为正时）
// [OUT  ] rChemMakeupG : REAL ｜ 助剂补加 g
// [OUT  ] nLevel       : INT  ｜ 0 正常 1 偏差 2 超限
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 当前浴比     : REAL
// 计算口径 / formula: ratio = L/kg；net = (evap+drag−return)·dt；makeup = max(net,0)；chem = makeup·gpl
// 调用示例 / usage:
//   rR := FC_DL_TextileDyeLiquorRatioCalc(rLiquorL := 3200.0, rFabricKg := 400.0,
//   rEvapLh := 18.0, rDragOutLh := 6.0, rReturnLh := 2.0, rDtH := 1.0,
//   rChemGpl := 2.5, rTargetRatio := 8.0, rRatio => rR, rNetLossL => rN,
//   rMakeupL => rM, rChemMakeupG => rC, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  1 min 周期（累计流量按小时率乘 dt）
// 运行环境 / env:   IEC 61131-3 标准 ST；净损失为负时不补料，避免浓度被稀释后重复加料
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TextileDyeLiquorRatioCalc : REAL
VAR_INPUT
    rLiquorL     : REAL;   // 液量 [L] / Liquor volume [L]
    rFabricKg    : REAL;   // 织物重 [kg] / Fabric weight [kg]
    rEvapLh      : REAL;   // 蒸发 [L/h] / Evaporation [L/h]
    rDragOutLh   : REAL;   // 带出 [L/h] / Drag-out [L/h]
    rReturnLh    : REAL;   // 回流 [L/h] / Return flow [L/h]
    rDtH         : REAL;   // 时长 [h] / Elapsed time [h]
    rChemGpl     : REAL;   // 助剂浓度 [g/L] / Chemical concentration [g/L]
    rTargetRatio : REAL;   // 目标浴比 [L/kg] / Target liquor ratio [L/kg]
END_VAR
VAR_OUTPUT
    rRatio       : REAL;   // 当前浴比 [L/kg] / Current liquor ratio [L/kg]
    rNetLossL    : REAL;   // 净损失 [L] / Net loss [L]
    rMakeupL     : REAL;   // 建议补水 [L] / Suggested makeup [L]
    rChemMakeupG : REAL;   // 助剂补加 [g] / Chemical makeup [g]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDevPct : REAL;        // 浴比偏差 [%] / Ratio deviation [%]
    rAbsDev : REAL;        // 偏差绝对值 [%] / Absolute deviation [%]
END_VAR
VAR CONSTANT
    DL_EPS : REAL := 1.0E-9;   // 分母零闸 [-] / Division-zero gate
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
END_VAR

FC_DL_TextileDyeLiquorRatioCalc := 0.0;
rRatio := 0.0;
rNetLossL := 0.0;
rMakeupL := 0.0;
rChemMakeupG := 0.0;
nLevel := 0;
bBad := FALSE;

IF NOT (rLiquorL > -DL_BIG AND rLiquorL < DL_BIG)
   OR NOT (rFabricKg > -DL_BIG AND rFabricKg < DL_BIG)
   OR NOT (rEvapLh > -DL_BIG AND rEvapLh < DL_BIG)
   OR NOT (rDragOutLh > -DL_BIG AND rDragOutLh < DL_BIG)
   OR NOT (rReturnLh > -DL_BIG AND rReturnLh < DL_BIG)
   OR NOT (rDtH > -DL_BIG AND rDtH < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF (rLiquorL <= 0.0) OR (rFabricKg <= DL_EPS) OR (rDtH <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rEvapLh < 0.0) OR (rDragOutLh < 0.0) OR (rReturnLh < 0.0) THEN
    // 三路流量都是速率幅值，负值属传感器错，不取绝对值掩盖
    bBad := TRUE;
    RETURN;
END_IF;
IF (rChemGpl < 0.0) OR (rTargetRatio <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rRatio := rLiquorL / rFabricKg;
rNetLossL := (rEvapLh + rDragOutLh - rReturnLh) * rDtH;

// 只有净损失为正才补水补料；净增时补水会进一步稀释，助剂按浓度守恒反而应停止补加
IF rNetLossL > 0.0 THEN
    rMakeupL := rNetLossL;
    rChemMakeupG := rMakeupL * rChemGpl;
ELSE
    rMakeupL := 0.0;
    rChemMakeupG := 0.0;
END_IF;

rDevPct := (rRatio - rTargetRatio) / rTargetRatio * 100.0;
rAbsDev := rDevPct;
IF rAbsDev < 0.0 THEN
    rAbsDev := -rAbsDev;
END_IF;

// 浴比偏小（液少）比偏大危险：染料浓度过高易色花，故负偏 5% 即报警，正偏 10% 才预警
IF rDevPct <= -5.0 THEN
    nLevel := 2;
ELSIF rAbsDev >= 10.0 THEN
    nLevel := 2;
ELSIF rAbsDev >= 3.0 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_TextileDyeLiquorRatioCalc := rRatio;
END_FUNCTION
