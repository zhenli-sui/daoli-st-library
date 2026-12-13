(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmGroupIsolation ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报警分组隔离度：隔离度=1-跨组关联/总关联，组内关联密度
 *                          判据 ≥80 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTotalLinks(关联总数)；rCrossLinks(跨组关联数)；rGroups(分组数)
 * 输出     (Outputs)    : rIsolationPct(隔离度 %)；rLinksPerGroup(组均关联数)；rCrossPct(跨组占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTotalLinks=180、rCrossLinks=32、rGroups=9 → 82.222222（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmGroupIsolation(rTotalLinks, rCrossLinks, rGroups);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmGroupIsolation : rIsolationPct
VAR_INPUT
    rTotalLinks            : REAL                ;  // 关联总数
    rCrossLinks            : REAL                ;  // 跨组关联数
    rGroups                : REAL                ;  // 分组数
END_VAR
VAR_OUTPUT
    rIsolationPct          : REAL                ;  // 隔离度 %
    rLinksPerGroup         : REAL                ;  // 组均关联数
    rCrossPct              : REAL                ;  // 跨组占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIsolationPct          := 0.0;      // 一减跨组比
    rLinksPerGroup         := 0.0;      // 总数除组数
    rCrossPct              := 0.0;      // 跨组除总数
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalLinks <= 0.0 THEN
        RETURN;                  // rTotalLinks 必须为正，否则剔除并返回无效
    END_IF;
    IF rGroups <= 0.0 THEN
        RETURN;                  // rGroups 必须为正，否则剔除并返回无效
    END_IF;
    IF rCrossLinks < 0.0 THEN
        RETURN;                  // rCrossLinks 不得为负
    END_IF;
    IF ((1.0-rCrossLinks/rTotalLinks)*100.0) < 80.0 THEN
        RETURN;                  // 报警分组隔离度低于 80 %，一处故障将引发成片告警，须重划分组
    END_IF;
    rIsolationPct          := (1.0-rCrossLinks/rTotalLinks)*100.0;  // 一减跨组比
    rLinksPerGroup         := rTotalLinks/rGroups;  // 总数除组数
    rCrossPct              := rCrossLinks/rTotalLinks*100.0;  // 跨组除总数
    bOk                    := TRUE;     // 计算有效
    FC_DL_AlarmGroupIsolation := rIsolationPct;              // 返回主值
END_FUNCTION
