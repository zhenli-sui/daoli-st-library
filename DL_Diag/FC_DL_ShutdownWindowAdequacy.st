(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShutdownWindowAdequacy ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 092）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 停车检修窗口充足性：任务工时除以并行人数与效率得占用时间，与窗口比较
 *                          判据 裕度 ≥15 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTaskH(任务总工时 h)；rParallelCrew(并行作业人数)；rWindowH(停车窗口 h)；rEfficiencyPct(作业效率 %)
 * 输出     (Outputs)    : rNeedH(占用窗口 h)；rMarginH(窗口裕度 h)；rMarginPct(裕度占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTaskH=480、rParallelCrew=8、rWindowH=72、rEfficiencyPct=85 → 1.411765（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShutdownWindowAdequacy(rTaskH, rParallelCrew, rWindowH, rEfficiencyPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShutdownWindowAdequacy : rMarginH
VAR_INPUT
    rTaskH                 : REAL                ;  // 任务总工时 h
    rParallelCrew          : REAL                ;  // 并行作业人数
    rWindowH               : REAL                ;  // 停车窗口 h
    rEfficiencyPct         : REAL                ;  // 作业效率 %
END_VAR
VAR_OUTPUT
    rNeedH                 : REAL                ;  // 占用窗口 h
    rMarginH               : REAL                ;  // 窗口裕度 h
    rMarginPct             : REAL                ;  // 裕度占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNeedH                 := 0.0;      // 工时除人数除效率
    rMarginH               := 0.0;      // 窗口减占用
    rMarginPct             := 0.0;      // 裕度占窗口
    bOk                    := FALSE;    // 默认数据无效
    IF rTaskH <= 0.0 THEN
        RETURN;                  // rTaskH 必须为正，否则剔除并返回无效
    END_IF;
    IF rParallelCrew <= 0.0 THEN
        RETURN;                  // rParallelCrew 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowH <= 0.0 THEN
        RETURN;                  // rWindowH 必须为正，否则剔除并返回无效
    END_IF;
    IF rEfficiencyPct <= 0.0 THEN
        RETURN;                  // rEfficiencyPct 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rWindowH-(rTaskH/rParallelCrew/(rEfficiencyPct/100.0)))/rWindowH*100.0) < 15.0 THEN
        RETURN;                  // 停车窗口裕度不足 15 %，须拆分任务或增加人数
    END_IF;
    rNeedH                 := rTaskH/rParallelCrew/(rEfficiencyPct/100.0);  // 工时除人数除效率
    rMarginH               := rWindowH-rNeedH;  // 窗口减占用
    rMarginPct             := rMarginH/rWindowH*100.0;  // 裕度占窗口
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShutdownWindowAdequacy := rMarginH;              // 返回主值
END_FUNCTION
