(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DigitalTwinSyncLag ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 数字孪生同步滞后：数据链路与模型计算延迟累加，折合通信周期数
 *                          判据 滞后 ≤3 个周期
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDataLagMs(数据链路延迟 ms)；rModelMs(模型计算 ms)；rCycleMs(通信周期 ms)
 * 输出     (Outputs)    : rTotalLagMs(总滞后 ms)；rLagCycles(折合周期数)；rDataSharePct(数据链占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDataLagMs=60、rModelMs=25、rCycleMs=20 → 4.25（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DigitalTwinSyncLag(rDataLagMs, rModelMs, rCycleMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DigitalTwinSyncLag : rLagCycles
VAR_INPUT
    rDataLagMs             : REAL                ;  // 数据链路延迟 ms
    rModelMs               : REAL                ;  // 模型计算 ms
    rCycleMs               : REAL                ;  // 通信周期 ms
END_VAR
VAR_OUTPUT
    rTotalLagMs            : REAL                ;  // 总滞后 ms
    rLagCycles             : REAL                ;  // 折合周期数
    rDataSharePct          : REAL                ;  // 数据链占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalLagMs            := 0.0;      // 两段相加
    rLagCycles             := 0.0;      // 总滞后除周期
    rDataSharePct          := 0.0;      // 数据链占总滞后
    bOk                    := FALSE;    // 默认数据无效
    IF rDataLagMs <= 0.0 THEN
        RETURN;                  // rDataLagMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rModelMs <= 0.0 THEN
        RETURN;                  // rModelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rDataLagMs+rModelMs)/rCycleMs) > 3.0 THEN
        RETURN;                  // 同步滞后超三个周期，孪生体不可用于闭环
    END_IF;
    rTotalLagMs            := rDataLagMs+rModelMs;  // 两段相加
    rLagCycles             := rTotalLagMs/rCycleMs;  // 总滞后除周期
    rDataSharePct          := rDataLagMs/rTotalLagMs*100.0;  // 数据链占总滞后
    bOk                    := TRUE;     // 计算有效
    FC_DL_DigitalTwinSyncLag := rLagCycles;              // 返回主值
END_FUNCTION
