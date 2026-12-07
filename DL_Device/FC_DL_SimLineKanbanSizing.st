(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimLineKanbanSizing
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真（看板数量）
 * 功能 (Function)       : 拉式补货看板数量与在制上限核算。看板数 = 需求率 × 补货
 *                         周期 × (1+安全系数) / 单箱容量，向上取整。少一张会断料、
 *                         多一张则把在制推高到掩盖问题；因此必须给「整张」结果而不是
 *                         小数，并同时输出理论在制上限（看板数 × 单箱容量）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Toyota 看板数量标准式
 *                         N=DT(1+α)/C 与《生产系统建模与仿真》在制上限口径；实现独立。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；TRUNC 为标准函数。
 * 接口约定 (Contract)   : 需求率 件/h，补货周期 min，安全系数小数，单箱容量 件。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rDemandPcsH : REAL ｜ 需求率 件/h
// [IN   ] rReplenMin  : REAL ｜ 补货周期 min（含运输与生产）
// [IN   ] rSafetyFac  : REAL ｜ 安全系数（0.1~0.5 典型）
// [IN   ] nBoxCap     : INT  ｜ 单箱容量 件
// [IN   ] nMinKanban  : INT  ｜ 最少看板数（工艺下限）
// [OUT  ] rNeedPcs    : REAL ｜ 需求件数（周期内）
// [OUT  ] nKanban     : INT  ｜ 看板张数
// [OUT  ] nWipMax     : INT  ｜ 在制上限 件
// [OUT  ] nLevel      : INT  ｜ 0 合理 1 触下限 2 参数异常
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 看板张数   : REAL ｜ 张，非法时返回 -1.0
// 计算口径 / formula: 需求=(D·t/60)(1+α)；张数=ceil(需求/箱容) 且不低于工艺下限；
//                     在制上限=张数·箱容
// 调用示例 / usage:
//   rN := FC_DL_SimLineKanbanSizing(rDemandPcsH := 120.0, rReplenMin := 95.0, rSafetyFac := 0.25,
//           nBoxCap := 20, nMinKanban := 4,
//           rNeedPcs => rNd, nKanban => nK, nWipMax => nW, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（需求率或补货周期变更时重算）
// 运行环境 / env:   IEC 61131-3 标准 ST；需求率须为稳态均值，季节性需分段重算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SimLineKanbanSizing : REAL
VAR_INPUT
    rDemandPcsH : REAL;   // 需求率 [pcs/h] / Demand rate [pcs/h]
    rReplenMin  : REAL;   // 补货周期 [min] / Replenishment lead time [min]
    rSafetyFac  : REAL;   // 安全系数 [-]/ Safety factor [-]
    nBoxCap     : INT;    // 箱容 [件] / Container capacity [-]
    nMinKanban  : INT;    // 工艺下限 [张] / Minimum kanban [-]
END_VAR
VAR_OUTPUT
    rNeedPcs    : REAL;   // 周期需求 [件] / Demand per cycle [-]
    nKanban     : INT;    // 看板张数 [张] / Kanban count [-]
    nWipMax     : INT;    // 在制上限 [件] / WIP ceiling [-]
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rQuot   : REAL;   // 张数商 / Quotient
    rCeil   : REAL;   // 向上取整结果 / Ceiling result
    nCalc   : INT;    // 计算张数 / Computed count
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;
    DL_EPS : REAL := 1.0E-6;
END_VAR

// 段 1｜预置
FC_DL_SimLineKanbanSizing := -1.0;
rNeedPcs := 0.0;
nKanban := 0;
nWipMax := 0;
nLevel := 0;
bBad := FALSE;
rQuot := 0.0;
rCeil := 0.0;
nCalc := 0;

// 段 2｜非有限拦截
IF NOT (rDemandPcsH > -DL_BIG AND rDemandPcsH < DL_BIG)
   OR NOT (rReplenMin > -DL_BIG AND rReplenMin < DL_BIG)
   OR NOT (rSafetyFac > -DL_BIG AND rSafetyFac < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：需求率与周期为正，箱容为正，下限非负，安全系数 (0,2)
IF rDemandPcsH <= 0.0 OR rReplenMin <= DL_EPS OR nBoxCap <= 0 OR nMinKanban < 0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rSafetyFac <= 0.0 OR rSafetyFac >= 2.0 THEN
    bBad := TRUE;   // 安全系数 >2 等于加倍库存，属参数错
    RETURN;
END_IF;

// 段 4｜周期需求
rNeedPcs := (rDemandPcsH * rReplenMin / 60.0) * (1.0 + rSafetyFac);
IF rNeedPcs <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 5｜向上取整（商非整数再补一张）
rQuot := rNeedPcs / INT_TO_REAL(nBoxCap);
rCeil := TRUNC(rQuot);
IF rQuot - rCeil > DL_EPS THEN
    rCeil := rCeil + 1.0;
END_IF;
nCalc := REAL_TO_INT(rCeil);

// 段 6｜工艺下限与在制上限
nKanban := nCalc;
IF nKanban < nMinKanban THEN
    nKanban := nMinKanban;
    nLevel := 1;   // 计算值低于工艺下限，按下限执行
END_IF;
nWipMax := nKanban * nBoxCap;

FC_DL_SimLineKanbanSizing := INT_TO_REAL(nKanban);
END_FUNCTION
