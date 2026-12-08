(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineAirflowBranchAlloc
 * 类型 (Type)           : FC（矿山：分支风量分配偏差校核）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山通风
 * 功能 (Function)       : 矿井总风量够不代表每个采区都够。本函数按各分支需风量占比
 *                         计算应得风量，与实测风量比较，给出偏差率与"欠风"标记。
 *                         欠风分支必须优先调风窗，不允许靠加大总风量掩盖——总风量
 *                         受限于风机能力且会增加漏风。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据按需分风与风量平衡原则独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 需风量总和为 0 时返回 -1，表示输入无效。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rQMeas   : REAL ｜ 本分支实测风量（m³/s）
// [IN ] rQNeed   : REAL ｜ 本分支需风量（m³/s）
// [IN ] rQNeedAll: REAL ｜ 全矿需风量之和（m³/s）
// [IN ] rQTotal  : REAL ｜ 全矿实测总风量（m³/s）
// [IN ] rTolPct  : REAL ｜ 允许欠风（%，默认 10.0）
// [OUT] rShould  : REAL ｜ 应得风量（m³/s）
// [OUT] rDevPct  : REAL ｜ 偏差率（%，负=欠风）
// [OUT] bShort   : BOOL ｜ 欠风
// 调用示例 / usage: rDev := FC_DL_MineAirflowBranchAlloc(28.4, 30.0, 210.0, 195.0, 10.0, rShould, bShort);
// 扫描周期 / scan:   随测风周期调用（通常 1~5 min）
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_MineAirflowBranchAlloc : REAL
VAR_INPUT
    rQMeas    : REAL;
    rQNeed    : REAL;
    rQNeedAll : REAL;
    rQTotal   : REAL;
    rTolPct   : REAL := 10.0;
END_VAR
VAR_OUTPUT
    rShould : REAL;
    bShort  : BOOL;
END_VAR
VAR
    rDev : REAL;
END_VAR

rShould := 0.0;
bShort := FALSE;
rDev := 0.0;

IF (rQNeedAll <= 0.0) OR (rQNeed <= 0.0) THEN
    FC_DL_MineAirflowBranchAlloc := -1.0;
    RETURN;
END_IF

// 按需风量占比分配总风量
rShould := rQTotal * (rQNeed / rQNeedAll);

IF rShould > 0.0 THEN
    rDev := (rQMeas - rShould) / rShould * 100.0;
END_IF

bShort := rDev < (0.0 - rTolPct);
FC_DL_MineAirflowBranchAlloc := rDev;
END_FUNCTION
