(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperWireRetentionCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（首程留着率）
 * 功能 (Function)       : 首程留着率与纤维流失核算。以上浆浓度与网下白水浓度之差
 *                         求留着率；再乘体积流量得纤维流失量（kg/h）。留着率骤降常先
 *                         于定量波动出现，是断纸与树皮点的早期征兆，故给出三级分级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《制浆造纸手册》第三册湿部化学章
 *                         「首程留着率 = 1 − 白水浓度/上网浓度」与 TAPPI TIP 0508-01
 *                         留着率测定口径；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 浓度百分数，流量 m³/h；留着率 %，流失量 kg/h。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rHeadboxConsPct  : REAL ｜ 上网浓度 %
// [IN   ] rWhiteWaterPct   : REAL ｜ 网下白水浓度 %
// [IN   ] rFlowM3h         : REAL ｜ 上浆体积流量 m³/h
// [IN   ] rTargetRetPct    : REAL ｜ 目标留着率 %
// [OUT  ] rRetPct          : REAL ｜ 首程留着率 %
// [OUT  ] rLossKgH         : REAL ｜ 纤维流失 kg/h
// [OUT  ] nLevel           : INT  ｜ 0 正常 1 偏低 2 严重偏低
// [OUT  ] bBad             : BOOL ｜ 入参非法
// [RET  ] 留着率          : REAL ｜ %，非法时返回 -1.0
// 计算口径 / formula: 留着= (1 − 白水浓度/上网浓度)·100 [%]；
//                     流失= Q·(上网−白水)/100·1000 [kg/h]（ρ 取 1.0 t/m³）
// 调用示例 / usage:
//   rR := FC_DL_PaperWireRetentionCalc(rHeadboxConsPct := 0.85, rWhiteWaterPct := 0.22,
//           rFlowM3h := 2850.0, rTargetRetPct := 78.0,
//           rRetPct => rRp, rLossKgH => rLoss, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  5 s 周期（白水浓度取样滞后，需与流量做时间对齐）
// 运行环境 / env:   IEC 61131-3 标准 ST；浓度须为同一取样点、同一时间基准
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperWireRetentionCalc : REAL
VAR_INPUT
    rHeadboxConsPct : REAL;   // 上网浓度 [%] / Headbox consistency [%]
    rWhiteWaterPct  : REAL;   // 白水浓度 [%] / White water consistency [%]
    rFlowM3h        : REAL;   // 上浆流量 [m3/h] / Stock flow [m3/h]
    rTargetRetPct   : REAL;   // 目标留着率 [%] / Target retention [%]
END_VAR
VAR_OUTPUT
    rRetPct         : REAL;   // 留着率 [%] / First-pass retention [%]
    rLossKgH        : REAL;   // 纤维流失 [kg/h] / Fibre loss [kg/h]
    nLevel          : INT;    // 等级 / Level
    bBad            : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDeficitPct     : REAL;   // 低于目标的百分点 [%] / Shortfall in points [%]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_PaperWireRetentionCalc := -1.0;
rRetPct := 0.0;
rLossKgH := 0.0;
nLevel := 0;
bBad := FALSE;
rDeficitPct := 0.0;

// 段 2｜非有限拦截
IF NOT (rHeadboxConsPct > -DL_BIG AND rHeadboxConsPct < DL_BIG)
   OR NOT (rWhiteWaterPct > -DL_BIG AND rWhiteWaterPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rFlowM3h > -DL_BIG AND rFlowM3h < DL_BIG)
   OR NOT (rTargetRetPct > -DL_BIG AND rTargetRetPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：上网浓度为正（分母），白水浓度不得高于上网浓度（否则留着率为负）
IF rHeadboxConsPct <= DL_EPS OR rFlowM3h <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rWhiteWaterPct < 0.0 OR rWhiteWaterPct > rHeadboxConsPct THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rTargetRetPct <= 0.0 OR rTargetRetPct >= 100.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜留着率
rRetPct := (1.0 - (rWhiteWaterPct / rHeadboxConsPct)) * 100.0;
IF NOT (rRetPct > -DL_BIG AND rRetPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 5｜纤维流失：浓度差 × 体积流量，×1000 得 kg/h
rLossKgH := (rFlowM3h * (rHeadboxConsPct - rWhiteWaterPct) / 100.0) * 1000.0;

// 段 6｜分级：低于目标 3 点预警、8 点严重
rDeficitPct := rTargetRetPct - rRetPct;
IF rDeficitPct >= 8.0 THEN
    nLevel := 2;
ELSIF rDeficitPct >= 3.0 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PaperWireRetentionCalc := rRetPct;
END_FUNCTION
