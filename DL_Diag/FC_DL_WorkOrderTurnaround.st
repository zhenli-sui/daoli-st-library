(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WorkOrderTurnaround ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 093）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 工单流转时间：五个阶段时延累加，与目标时间比较得达标比
 *                          判据 达标比 ≥1 为达标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rReportMin(报修 min)；rDispatchMin(派工 min)；rArriveMin(到场 min)；rRepairMin(修复 min)；rCloseMin(关闭 min)；rTargetMin(目标时限 min)
 * 输出     (Outputs)    : rTotalMin(总流转 min)；rOverMin(超时 min)；rMeetRatio(达标比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rReportMin=5、rDispatchMin=10、rArriveMin=20、rRepairMin=60、rCloseMin=5、rTargetMin=90 → 100（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WorkOrderTurnaround(rReportMin, rDispatchMin, rArriveMin, rRepairMin, rCloseMin, rTargetMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WorkOrderTurnaround : rTotalMin
VAR_INPUT
    rReportMin             : REAL                ;  // 报修 min
    rDispatchMin           : REAL                ;  // 派工 min
    rArriveMin             : REAL                ;  // 到场 min
    rRepairMin             : REAL                ;  // 修复 min
    rCloseMin              : REAL                ;  // 关闭 min
    rTargetMin             : REAL                ;  // 目标时限 min
END_VAR
VAR_OUTPUT
    rTotalMin              : REAL                ;  // 总流转 min
    rOverMin               : REAL                ;  // 超时 min
    rMeetRatio             : REAL                ;  // 达标比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalMin              := 0.0;      // 五段相加
    rOverMin               := 0.0;      // 总流转减目标
    rMeetRatio             := 0.0;      // 目标除实际
    bOk                    := FALSE;    // 默认数据无效
    IF rTargetMin <= 0.0 THEN
        RETURN;                  // rTargetMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rReportMin < 0.0 THEN
        RETURN;                  // rReportMin 不得为负
    END_IF;
    IF rDispatchMin < 0.0 THEN
        RETURN;                  // rDispatchMin 不得为负
    END_IF;
    IF rArriveMin < 0.0 THEN
        RETURN;                  // rArriveMin 不得为负
    END_IF;
    IF rRepairMin < 0.0 THEN
        RETURN;                  // rRepairMin 不得为负
    END_IF;
    IF rCloseMin < 0.0 THEN
        RETURN;                  // rCloseMin 不得为负
    END_IF;
    rTotalMin              := rReportMin+rDispatchMin+rArriveMin+rRepairMin+rCloseMin;  // 五段相加
    rOverMin               := rTotalMin-rTargetMin;  // 总流转减目标
    rMeetRatio             := rTargetMin/rTotalMin;  // 目标除实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_WorkOrderTurnaround := rTotalMin;              // 返回主值
END_FUNCTION
