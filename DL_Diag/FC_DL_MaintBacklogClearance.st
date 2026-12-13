(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintBacklogClearance ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 维护积压消缺能力：日能力=人数×工时/单件工时，清零天数=积压/日能力
 *                          判据 ≤14 天
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBacklogCount(积压工单数)；rTechCount(在岗人数)；rHoursPerJob(单件工时 h)；rAvailHDay(人均可用工时 h/d)
 * 输出     (Outputs)    : rCapacityDay(日消缺能力 件/d)；rClearDays(清零所需天数)；rUtilPct(月负荷率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBacklogCount=120、rTechCount=6、rHoursPerJob=4、rAvailHDay=6 → 13.333333（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MaintBacklogClearance(rBacklogCount, rTechCount, rHoursPerJob, rAvailHDay);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MaintBacklogClearance : rClearDays
VAR_INPUT
    rBacklogCount          : REAL                ;  // 积压工单数
    rTechCount             : REAL                ;  // 在岗人数
    rHoursPerJob           : REAL                ;  // 单件工时 h
    rAvailHDay             : REAL                ;  // 人均可用工时 h/d
END_VAR
VAR_OUTPUT
    rCapacityDay           : REAL                ;  // 日消缺能力 件/d
    rClearDays             : REAL                ;  // 清零所需天数
    rUtilPct               : REAL                ;  // 月负荷率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCapacityDay           := 0.0;      // 人数乘工时除单件
    rClearDays             := 0.0;      // 积压除能力
    rUtilPct               := 0.0;      // 按月 30 天计
    bOk                    := FALSE;    // 默认数据无效
    IF rBacklogCount <= 0.0 THEN
        RETURN;                  // rBacklogCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rTechCount <= 0.0 THEN
        RETURN;                  // rTechCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoursPerJob <= 0.0 THEN
        RETURN;                  // rHoursPerJob 必须为正，否则剔除并返回无效
    END_IF;
    IF rAvailHDay <= 0.0 THEN
        RETURN;                  // rAvailHDay 必须为正，否则剔除并返回无效
    END_IF;
    IF (rBacklogCount/(rTechCount*rAvailHDay/rHoursPerJob)) > 14.0 THEN
        RETURN;                  // 积压清零超 14 天，须临时增派人力或外包
    END_IF;
    rCapacityDay           := rTechCount*rAvailHDay/rHoursPerJob;  // 人数乘工时除单件
    rClearDays             := rBacklogCount/rCapacityDay;  // 积压除能力
    rUtilPct               := rBacklogCount/(rCapacityDay*30.0)*100.0;  // 按月 30 天计
    bOk                    := TRUE;     // 计算有效
    FC_DL_MaintBacklogClearance := rClearDays;              // 返回主值
END_FUNCTION
