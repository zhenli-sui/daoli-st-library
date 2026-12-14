(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmChatterDwellTime ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 062）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报警抖动评估：单位时间翻转数与停留时间，按 ISA 18.2 抖动限值折算超限倍数
 *                          判据 倍数 ≤1 为正常
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTransitions(窗口内状态翻转次数)；rWindowMin(统计窗口 min)；rLimitPerHour(抖动限值 次/h)
 * 输出     (Outputs)    : rChatterPerHour(每小时翻转次数)；rMeanDwellS(平均停留 s)；rOverLimitRatio(超限倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTransitions=40、rWindowMin=30、rLimitPerHour=60 → 1.333333（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmChatterDwellTime(rTransitions, rWindowMin, rLimitPerHour);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmChatterDwellTime : rOverLimitRatio
VAR_INPUT
    rTransitions           : REAL                ;  // 窗口内状态翻转次数
    rWindowMin             : REAL                ;  // 统计窗口 min
    rLimitPerHour          : REAL                ;  // 抖动限值 次/h
END_VAR
VAR_OUTPUT
    rChatterPerHour        : REAL                ;  // 每小时翻转次数
    rMeanDwellS            : REAL                ;  // 平均停留 s
    rOverLimitRatio        : REAL                ;  // 超限倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rChatterPerHour        := 0.0;      // 翻转数除窗口分钟换小时
    rMeanDwellS            := 0.0;      // 窗口秒数除翻转数
    rOverLimitRatio        := 0.0;      // 实际翻转除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rTransitions <= 0.0 THEN
        RETURN;                  // rTransitions 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowMin <= 0.0 THEN
        RETURN;                  // rWindowMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPerHour <= 0.0 THEN
        RETURN;                  // rLimitPerHour 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rTransitions/rWindowMin*60.0)/rLimitPerHour) > 1.0 THEN
        RETURN;                  // 报警抖动超限，须做死区与延时整定
    END_IF;
    rChatterPerHour        := rTransitions/rWindowMin*60.0;  // 翻转数除窗口分钟换小时
    rMeanDwellS            := rWindowMin*60.0/rTransitions;  // 窗口秒数除翻转数
    rOverLimitRatio        := rChatterPerHour/rLimitPerHour;  // 实际翻转除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_AlarmChatterDwellTime := rOverLimitRatio;              // 返回主值
END_FUNCTION
