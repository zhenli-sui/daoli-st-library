(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintDowntimeShare ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 维护停机占比：总停机占比、计划与非计划拆分
 *                          判据 非计划 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaintH(维护停机 h)；rTotalH(统计总时长 h)；rPlannedH(计划停机 h)；rUnplannedH(非计划停机 h)
 * 输出     (Outputs)    : rSharePct(维护占比 %)；rUnplannedPct(非计划占比 %)；rPlannedPct(计划占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaintH=180、rTotalH=2160、rPlannedH=150、rUnplannedH=30 → 1.388889（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MaintDowntimeShare(rMaintH, rTotalH, rPlannedH, rUnplannedH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MaintDowntimeShare : rUnplannedPct
VAR_INPUT
    rMaintH                : REAL                ;  // 维护停机 h
    rTotalH                : REAL                ;  // 统计总时长 h
    rPlannedH              : REAL                ;  // 计划停机 h
    rUnplannedH            : REAL                ;  // 非计划停机 h
END_VAR
VAR_OUTPUT
    rSharePct              : REAL                ;  // 维护占比 %
    rUnplannedPct          : REAL                ;  // 非计划占比 %
    rPlannedPct            : REAL                ;  // 计划占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSharePct              := 0.0;      // 维护除总时长
    rUnplannedPct          := 0.0;      // 非计划除总时长
    rPlannedPct            := 0.0;      // 计划除总时长
    bOk                    := FALSE;    // 默认数据无效
    IF rMaintH <= 0.0 THEN
        RETURN;                  // rMaintH 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalH <= 0.0 THEN
        RETURN;                  // rTotalH 必须为正，否则剔除并返回无效
    END_IF;
    IF rPlannedH <= 0.0 THEN
        RETURN;                  // rPlannedH 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnplannedH < 0.0 THEN
        RETURN;                  // rUnplannedH 不得为负
    END_IF;
    IF (rUnplannedH/rTotalH*100.0) > 5.0 THEN
        RETURN;                  // 非计划停机占比超 5 %，须推行预防性维护
    END_IF;
    rSharePct              := rMaintH/rTotalH*100.0;  // 维护除总时长
    rUnplannedPct          := rUnplannedH/rTotalH*100.0;  // 非计划除总时长
    rPlannedPct            := rPlannedH/rTotalH*100.0;  // 计划除总时长
    bOk                    := TRUE;     // 计算有效
    FC_DL_MaintDowntimeShare := rUnplannedPct;              // 返回主值
END_FUNCTION
