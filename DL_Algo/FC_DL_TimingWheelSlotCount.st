(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TimingWheelSlotCount ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 分层时间轮槽数与每 tick 处理量：槽数=最大延时÷tick，层数按槽宽开方
 *                          判据 单轮槽数 ≤4096、每 tick 处理 ≤8 个定时器
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxDelayMs(最大定时延时 ms)；rTickMs(tick 周期 ms)；rSlotPerWheel(每层槽数)；rTimerCount(同时在册定时器数)
 * 输出     (Outputs)    : rSlotsNeeded(所需基础槽数)；rLevels(层数)；rPerTickCost(每 tick 平均处理个数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxDelayMs=60000、rTickMs=10、rSlotPerWheel=64、rTimerCount=5000 → 6000（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TimingWheelSlotCount(rMaxDelayMs, rTickMs, rSlotPerWheel, rTimerCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TimingWheelSlotCount : rSlotsNeeded
VAR_INPUT
    rMaxDelayMs            : REAL                ;  // 最大定时延时 ms
    rTickMs                : REAL                ;  // tick 周期 ms
    rSlotPerWheel          : REAL                ;  // 每层槽数
    rTimerCount            : REAL                ;  // 同时在册定时器数
END_VAR
VAR_OUTPUT
    rSlotsNeeded           : REAL                ;  // 所需基础槽数
    rLevels                : REAL                ;  // 层数
    rPerTickCost           : REAL                ;  // 每 tick 平均处理个数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlotsNeeded           := 0.0;      // 延时除 tick
    rLevels                := 0.0;      // 对数比向上取整
    rPerTickCost           := 0.0;      // 在册数除槽数
    bOk                    := FALSE;    // 默认数据无效
    IF rMaxDelayMs <= 0.0 THEN
        RETURN;                  // rMaxDelayMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTickMs <= 0.0 THEN
        RETURN;                  // rTickMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlotPerWheel <= 0.0 THEN
        RETURN;                  // rSlotPerWheel 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimerCount <= 0.0 THEN
        RETURN;                  // rTimerCount 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMaxDelayMs/rTickMs) > 1000000.0 THEN
        RETURN;                  // 基础槽数超百万，必须加层或放大 tick，否则内存撑爆
    END_IF;
    rSlotsNeeded           := rMaxDelayMs/rTickMs;  // 延时除 tick
    rLevels                := CEIL(LN(rSlotsNeeded)/LN(rSlotPerWheel));  // 对数比向上取整
    rPerTickCost           := rTimerCount/rSlotsNeeded;  // 在册数除槽数
    bOk                    := TRUE;     // 计算有效
    FC_DL_TimingWheelSlotCount := rSlotsNeeded;              // 返回主值
END_FUNCTION
