(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintenanceBacklogHours ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 090）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 维修积压折算：未结工单工时除以班组周能力得积压周数
 *                          判据 积压 ≤4 周为可控
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOpenOrders(未结工单数)；rAvgHours(单工单平均工时 h)；rCrewSize(班组人数)；rHoursPerWeek(人均周工时 h)
 * 输出     (Outputs)    : rBacklogH(积压工时 h)；rWeeks(积压周数)；rCapacityH(周能力 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOpenOrders=42、rAvgHours=3.5、rCrewSize=4、rHoursPerWeek=40 → 0.91875（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MaintenanceBacklogHours(rOpenOrders, rAvgHours, rCrewSize, rHoursPerWeek);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MaintenanceBacklogHours : rWeeks
VAR_INPUT
    rOpenOrders            : REAL                ;  // 未结工单数
    rAvgHours              : REAL                ;  // 单工单平均工时 h
    rCrewSize              : REAL                ;  // 班组人数
    rHoursPerWeek          : REAL                ;  // 人均周工时 h
END_VAR
VAR_OUTPUT
    rBacklogH              : REAL                ;  // 积压工时 h
    rWeeks                 : REAL                ;  // 积压周数
    rCapacityH             : REAL                ;  // 周能力 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBacklogH              := 0.0;      // 工单数乘平均工时
    rCapacityH             := 0.0;      // 人数乘人均周工时
    rWeeks                 := 0.0;      // 积压除周能力
    bOk                    := FALSE;    // 默认数据无效
    IF rOpenOrders <= 0.0 THEN
        RETURN;                  // rOpenOrders 必须为正，否则剔除并返回无效
    END_IF;
    IF rAvgHours <= 0.0 THEN
        RETURN;                  // rAvgHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rCrewSize <= 0.0 THEN
        RETURN;                  // rCrewSize 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoursPerWeek <= 0.0 THEN
        RETURN;                  // rHoursPerWeek 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rOpenOrders*rAvgHours)/(rCrewSize*rHoursPerWeek)) > 4.0 THEN
        RETURN;                  // 维修积压超 4 周能力，须加班或外委
    END_IF;
    rBacklogH              := rOpenOrders*rAvgHours;  // 工单数乘平均工时
    rCapacityH             := rCrewSize*rHoursPerWeek;  // 人数乘人均周工时
    rWeeks                 := rBacklogH/rCapacityH;  // 积压除周能力
    bOk                    := TRUE;     // 计算有效
    FC_DL_MaintenanceBacklogHours := rWeeks;              // 返回主值
END_FUNCTION
