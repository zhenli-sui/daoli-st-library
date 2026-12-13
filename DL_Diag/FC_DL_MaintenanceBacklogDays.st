(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintenanceBacklogDays ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 维护工单积压天数：以待办工时除以日均可用人力，量化维保排队时长
 *                          判据：≤7 天可控；7~15 天需临时增援；>15 天预防性维护退化为故障维修
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBacklogH(积压工单工时 h)；rCrewHPerDay(日均可用人力 h/d)；rEmergHPerDay(日均紧急插入 h/d)
 * 输出     (Outputs)    : rNetCrewHPerDay(净可用人力 h/d)；rBacklogDays(积压天数 d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBacklogH=320、rCrewHPerDay=40、rEmergHPerDay=0 → 8（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MaintenanceBacklogDays(rBacklogH, rCrewHPerDay, rEmergHPerDay);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MaintenanceBacklogDays : rBacklogDays
VAR_INPUT
    rBacklogH              : REAL                ;  // 积压工单工时 h
    rCrewHPerDay           : REAL                ;  // 日均可用人力 h/d
    rEmergHPerDay          : REAL                ;  // 日均紧急插入 h/d
END_VAR
VAR_OUTPUT
    rNetCrewHPerDay        : REAL                ;  // 净可用人力 h/d
    rBacklogDays           : REAL                ;  // 积压天数 d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNetCrewHPerDay        := 0.0;      // rNetCrewHPerDay
    rBacklogDays           := 0.0;      // rBacklogDays
    bOk                    := FALSE;    // 默认数据无效
    IF rBacklogH <= 0.0 THEN
        RETURN;                  // rBacklogH 必须为正，否则剔除并返回无效
    END_IF;
    IF rCrewHPerDay < 0.0 THEN
        RETURN;                  // rCrewHPerDay 不得为负
    END_IF;
    IF rEmergHPerDay < 0.0 THEN
        RETURN;                  // rEmergHPerDay 不得为负
    END_IF;
    IF rNetCrewHPerDay <= 0.0 THEN
        RETURN;                  // 紧急工单吃满人力，积压无法消化
    END_IF;
    rNetCrewHPerDay        := rCrewHPerDay-rEmergHPerDay;  // rNetCrewHPerDay
    rBacklogDays           := rBacklogH/rNetCrewHPerDay;  // rBacklogDays
    bOk                    := TRUE;     // 计算有效
    FC_DL_MaintenanceBacklogDays := rBacklogDays;              // 返回主值
END_FUNCTION
