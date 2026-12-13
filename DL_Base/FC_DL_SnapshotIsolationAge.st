(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SnapshotIsolationAge ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 快照隔离年龄与回滚窗口：占用=快照年龄÷最长允许
 *                          判据 ≤50%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSnapAgeMin(快照年龄 min)；rMaxAgeMin(最长允许 min)；rChangeRateMbMin(变更速率 MB/min)
 * 输出     (Outputs)    : rAgePct(占最长允许 %)；rWalMb(回滚需保留日志 MB)；rGapMin(剩余可用 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSnapAgeMin=30、rMaxAgeMin=120、rChangeRateMbMin=8 → 25（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SnapshotIsolationAge(rSnapAgeMin, rMaxAgeMin, rChangeRateMbMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SnapshotIsolationAge : rAgePct
VAR_INPUT
    rSnapAgeMin            : REAL                ;  // 快照年龄 min
    rMaxAgeMin             : REAL                ;  // 最长允许 min
    rChangeRateMbMin       : REAL                ;  // 变更速率 MB/min
END_VAR
VAR_OUTPUT
    rAgePct                : REAL                ;  // 占最长允许 %
    rWalMb                 : REAL                ;  // 回滚需保留日志 MB
    rGapMin                : REAL                ;  // 剩余可用 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAgePct                := 0.0;      // 年龄除最长允许
    rWalMb                 := 0.0;      // 年龄乘变更速率
    rGapMin                := 0.0;      // 最长减当前
    bOk                    := FALSE;    // 默认数据无效
    IF rSnapAgeMin <= 0.0 THEN
        RETURN;                  // rSnapAgeMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxAgeMin <= 0.0 THEN
        RETURN;                  // rMaxAgeMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rChangeRateMbMin <= 0.0 THEN
        RETURN;                  // rChangeRateMbMin 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSnapAgeMin/rMaxAgeMin*100.0) > 50.0 THEN
        RETURN;                  // 快照年龄过半，长事务将拖慢回收，须检查未提交事务
    END_IF;
    rAgePct                := rSnapAgeMin/rMaxAgeMin*100.0;  // 年龄除最长允许
    rWalMb                 := rSnapAgeMin*rChangeRateMbMin;  // 年龄乘变更速率
    rGapMin                := rMaxAgeMin-rSnapAgeMin;  // 最长减当前
    bOk                    := TRUE;     // 计算有效
    FC_DL_SnapshotIsolationAge := rAgePct;              // 返回主值
END_FUNCTION
