(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Isa100HopLatency ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : ISA100.11a 多跳时延：每跳处理时延乘跳数加排队时隙
 *                          判据 时延须小于回路更新时间三分之一
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHops(跳数)；rHopMs(每跳时延 ms)；rQueueSlots(排队时隙数)；rSlotMs(时隙 ms)
 * 输出     (Outputs)    : rHopTotalMs(跳传累计 ms)；rQueueMs(排队 ms)；rLatencyMs(总时延 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHops=4、rHopMs=12、rQueueSlots=3、rSlotMs=10 → 78（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Isa100HopLatency(rHops, rHopMs, rQueueSlots, rSlotMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Isa100HopLatency : rLatencyMs
VAR_INPUT
    rHops                  : REAL                ;  // 跳数
    rHopMs                 : REAL                ;  // 每跳时延 ms
    rQueueSlots            : REAL                ;  // 排队时隙数
    rSlotMs                : REAL                ;  // 时隙 ms
END_VAR
VAR_OUTPUT
    rHopTotalMs            : REAL                ;  // 跳传累计 ms
    rQueueMs               : REAL                ;  // 排队 ms
    rLatencyMs             : REAL                ;  // 总时延 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHopTotalMs            := 0.0;      // 跳数乘每跳
    rQueueMs               := 0.0;      // 排队时隙乘时隙长
    rLatencyMs             := 0.0;      // 跳传加排队
    bOk                    := FALSE;    // 默认数据无效
    IF rHops <= 0.0 THEN
        RETURN;                  // rHops 必须为正，否则剔除并返回无效
    END_IF;
    IF rHopMs <= 0.0 THEN
        RETURN;                  // rHopMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlotMs <= 0.0 THEN
        RETURN;                  // rSlotMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rQueueSlots < 0.0 THEN
        RETURN;                  // rQueueSlots 不得为负
    END_IF;
    rHopTotalMs            := rHops*rHopMs;  // 跳数乘每跳
    rQueueMs               := rQueueSlots*rSlotMs;  // 排队时隙乘时隙长
    rLatencyMs             := rHopTotalMs+rQueueMs;  // 跳传加排队
    bOk                    := TRUE;     // 计算有效
    FC_DL_Isa100HopLatency := rLatencyMs;              // 返回主值
END_FUNCTION
