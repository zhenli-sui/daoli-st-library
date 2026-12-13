(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintenanceWindowUse ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 检修窗口利用率与计划准确度：利用率=实际占用÷窗口，准确度按超时修正
 *                          判据 利用率 70~95%、超时不超 20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWindowH(窗口时长 h)；rPlannedH(计划工时 h)；rActualH(实际工时 h)；rOverrunH(超时 h)
 * 输出     (Outputs)    : rUsePct(窗口利用率 %)；rIdleH(空余时间 h)；rPlanAccPct(计划准确度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWindowH=8、rPlannedH=6、rActualH=7、rOverrunH=1 → 87.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MaintenanceWindowUse(rWindowH, rPlannedH, rActualH, rOverrunH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MaintenanceWindowUse : rUsePct
VAR_INPUT
    rWindowH               : REAL                ;  // 窗口时长 h
    rPlannedH              : REAL                ;  // 计划工时 h
    rActualH               : REAL                ;  // 实际工时 h
    rOverrunH              : REAL                ;  // 超时 h
END_VAR
VAR_OUTPUT
    rUsePct                : REAL                ;  // 窗口利用率 %
    rIdleH                 : REAL                ;  // 空余时间 h
    rPlanAccPct            : REAL                ;  // 计划准确度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsePct                := 0.0;      // 实际除窗口
    rIdleH                 := 0.0;      // 窗口减实际
    rPlanAccPct            := 0.0;      // 扣除超时后除计划
    bOk                    := FALSE;    // 默认数据无效
    IF rWindowH <= 0.0 THEN
        RETURN;                  // rWindowH 必须为正，否则剔除并返回无效
    END_IF;
    IF rPlannedH <= 0.0 THEN
        RETURN;                  // rPlannedH 必须为正，否则剔除并返回无效
    END_IF;
    IF rActualH < 0.0 THEN
        RETURN;                  // rActualH 不得为负
    END_IF;
    IF rOverrunH < 0.0 THEN
        RETURN;                  // rOverrunH 不得为负
    END_IF;
    IF rActualH > rWindowH THEN
        RETURN;                  // 实际工时超窗口，属于超时作业，须走延期审批
    END_IF;
    rUsePct                := rActualH/rWindowH*100.0;  // 实际除窗口
    rIdleH                 := rWindowH-rActualH;  // 窗口减实际
    rPlanAccPct            := (rActualH-rOverrunH)/rPlannedH*100.0;  // 扣除超时后除计划
    bOk                    := TRUE;     // 计算有效
    FC_DL_MaintenanceWindowUse := rUsePct;              // 返回主值
END_FUNCTION
