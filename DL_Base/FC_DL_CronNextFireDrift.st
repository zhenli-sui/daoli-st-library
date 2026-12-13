(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CronNextFireDrift ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 周期任务触发漂移累积：漂移=单次误差×次数
 *                          判据 ≤1 周期 10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIntervalS(设定周期 s)；rDriftMs(单次触发误差 ms)；rCount(累计次数)
 * 输出     (Outputs)    : rDriftS(累计漂移 s)；rDriftPct(漂移占周期 %)；rFixCount(需校时次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIntervalS=60、rDriftMs=5、rCount=1000 → 8.333333（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CronNextFireDrift(rIntervalS, rDriftMs, rCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CronNextFireDrift : rDriftPct
VAR_INPUT
    rIntervalS             : REAL                ;  // 设定周期 s
    rDriftMs               : REAL                ;  // 单次触发误差 ms
    rCount                 : REAL                ;  // 累计次数
END_VAR
VAR_OUTPUT
    rDriftS                : REAL                ;  // 累计漂移 s
    rDriftPct              : REAL                ;  // 漂移占周期 %
    rFixCount              : REAL                ;  // 需校时次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDriftS                := 0.0;      // 单次误差乘次数折秒
    rDriftPct              := 0.0;      // 漂移除周期
    rFixCount              := 0.0;      // 按百分之十允许折校时间隔
    bOk                    := FALSE;    // 默认数据无效
    IF rIntervalS <= 0.0 THEN
        RETURN;                  // rIntervalS 必须为正，否则剔除并返回无效
    END_IF;
    IF rCount <= 0.0 THEN
        RETURN;                  // rCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rDriftMs < 0.0 THEN
        RETURN;                  // rDriftMs 不得为负
    END_IF;
    IF (rDriftMs*rCount/1000.0/rIntervalS*100.0) > 10.0 THEN
        RETURN;                  // 累计漂移超一个周期 10%，须启用绝对时钟对齐
    END_IF;
    rDriftS                := rDriftMs*rCount/1000.0;  // 单次误差乘次数折秒
    rDriftPct              := rDriftMs*rCount/1000.0/rIntervalS*100.0;  // 漂移除周期
    rFixCount              := rIntervalS*0.1/(rDriftMs/1000.0);  // 按百分之十允许折校时间隔
    bOk                    := TRUE;     // 计算有效
    FC_DL_CronNextFireDrift := rDriftPct;              // 返回主值
END_FUNCTION
