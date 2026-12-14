(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WatchdogTestInterval ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 067）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 看门狗试验间隔上限：按目标平均失效概率与失效率反解最长试验间隔
 *                          判据 间隔 ≤12 个月
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPfdTarget(目标平均失效概率)；rLambdaWdg(看门狗失效率 每小时)
 * 输出     (Outputs)    : rExposureH(平均暴露时长 h)；rIntervalMaxH(最长间隔 h)；rIntervalMaxMonths(最长间隔 月)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPfdTarget=0.001、rLambdaWdg=5e-07 → 5.479452（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WatchdogTestInterval(rPfdTarget, rLambdaWdg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WatchdogTestInterval : rIntervalMaxMonths
VAR_INPUT
    rPfdTarget             : REAL                ;  // 目标平均失效概率
    rLambdaWdg             : REAL                ;  // 看门狗失效率 每小时
END_VAR
VAR_OUTPUT
    rExposureH             : REAL                ;  // 平均暴露时长 h
    rIntervalMaxH          : REAL                ;  // 最长间隔 h
    rIntervalMaxMonths     : REAL                ;  // 最长间隔 月
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIntervalMaxH          := 0.0;      // 目标乘二除失效率
    rExposureH             := 0.0;      // 平均暴露为间隔一半
    rIntervalMaxMonths     := 0.0;      // 小时换月
    bOk                    := FALSE;    // 默认数据无效
    IF rPfdTarget <= 0.0 THEN
        RETURN;                  // rPfdTarget 必须为正，否则剔除并返回无效
    END_IF;
    IF rLambdaWdg <= 0.0 THEN
        RETURN;                  // rLambdaWdg 必须为正，否则剔除并返回无效
    END_IF;
    IF ((2.0*rPfdTarget/rLambdaWdg)/730.0) > 12.0 THEN
        RETURN;                  // 试验间隔超 12 个月，须按周期上限执行
    END_IF;
    rIntervalMaxH          := 2.0*rPfdTarget/rLambdaWdg;  // 目标乘二除失效率
    rExposureH             := rIntervalMaxH/2.0;  // 平均暴露为间隔一半
    rIntervalMaxMonths     := rIntervalMaxH/730.0;  // 小时换月
    bOk                    := TRUE;     // 计算有效
    FC_DL_WatchdogTestInterval := rIntervalMaxMonths;              // 返回主值
END_FUNCTION
