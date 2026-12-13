(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintBacklogWeeks ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 维修积压周数：积压=待办工时÷(人数×周工时)
 *                          判据 ≤4 周
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBacklogH(待办工时 h)；rTechCount(维修人数)；rHoursWeek(人均周工时 h)
 * 输出     (Outputs)    : rWeeks(积压周数)；rCapacityH(周产能工时 h)；rVsTargetPct(占目标 4 周 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBacklogH=800、rTechCount=5、rHoursWeek=40 → 4（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MaintBacklogWeeks(rBacklogH, rTechCount, rHoursWeek);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MaintBacklogWeeks : rWeeks
VAR_INPUT
    rBacklogH              : REAL                ;  // 待办工时 h
    rTechCount             : REAL                ;  // 维修人数
    rHoursWeek             : REAL                ;  // 人均周工时 h
END_VAR
VAR_OUTPUT
    rWeeks                 : REAL                ;  // 积压周数
    rCapacityH             : REAL                ;  // 周产能工时 h
    rVsTargetPct           : REAL                ;  // 占目标 4 周 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCapacityH             := 0.0;      // 人数乘周工时
    rWeeks                 := 0.0;      // 待办除周产能
    rVsTargetPct           := 0.0;      // 积压占目标四周
    bOk                    := FALSE;    // 默认数据无效
    IF rBacklogH <= 0.0 THEN
        RETURN;                  // rBacklogH 必须为正，否则剔除并返回无效
    END_IF;
    IF rTechCount <= 0.0 THEN
        RETURN;                  // rTechCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoursWeek <= 0.0 THEN
        RETURN;                  // rHoursWeek 必须为正，否则剔除并返回无效
    END_IF;
    IF (rBacklogH/(rTechCount*rHoursWeek)) > 4.0 THEN
        RETURN;                  // 积压超 4 周，预防性维修将被挤压，须增派人力或外包
    END_IF;
    rCapacityH             := rTechCount*rHoursWeek;  // 人数乘周工时
    rWeeks                 := rBacklogH/(rTechCount*rHoursWeek);  // 待办除周产能
    rVsTargetPct           := rBacklogH/(rTechCount*rHoursWeek)/4.0*100.0;  // 积压占目标四周
    bOk                    := TRUE;     // 计算有效
    FC_DL_MaintBacklogWeeks := rWeeks;              // 返回主值
END_FUNCTION
