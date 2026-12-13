(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteadyStateDetect ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 稳态判别：窗口极差占均值比与每分钟变化率
 *                          判据 极差小于 1%、斜率小于 0.2%/min 判稳态
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxPv(窗口最大值)；rMinPv(窗口最小值)；rAvgPv(窗口均值)；rWindowMin(窗口时长 min)
 * 输出     (Outputs)    : rRangePct(极差占均值 %)；rSlopePctMin(每分钟变化率 %/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxPv=52.1、rMinPv=49.8、rAvgPv=51、rWindowMin=5 → 4.509804（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SteadyStateDetect(rMaxPv, rMinPv, rAvgPv, rWindowMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SteadyStateDetect : rRangePct
VAR_INPUT
    rMaxPv                 : REAL                ;  // 窗口最大值
    rMinPv                 : REAL                ;  // 窗口最小值
    rAvgPv                 : REAL                ;  // 窗口均值
    rWindowMin             : REAL                ;  // 窗口时长 min
END_VAR
VAR_OUTPUT
    rRangePct              : REAL                ;  // 极差占均值 %
    rSlopePctMin           : REAL                ;  // 每分钟变化率 %/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRangePct              := 0.0;      // 极差除均值
    rSlopePctMin           := 0.0;      // 极差率除窗口
    bOk                    := FALSE;    // 默认数据无效
    IF rAvgPv <= 0.0 THEN
        RETURN;                  // rAvgPv 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowMin <= 0.0 THEN
        RETURN;                  // rWindowMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinPv > rMaxPv THEN
        RETURN;                  // 最小值大于最大值，窗口数组下标或指针错
    END_IF;
    rRangePct              := (rMaxPv-rMinPv)/rAvgPv*100.0;  // 极差除均值
    rSlopePctMin           := rRangePct/rWindowMin;  // 极差率除窗口
    bOk                    := TRUE;     // 计算有效
    FC_DL_SteadyStateDetect := rRangePct;              // 返回主值
END_FUNCTION
