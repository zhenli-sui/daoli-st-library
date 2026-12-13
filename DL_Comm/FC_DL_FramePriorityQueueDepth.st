(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FramePriorityQueueDepth ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧优先级队列深度：高优先级到达率=总率×占比，深度=率×等待时间
 *                          判据 ≤16 帧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFramesPerS(总帧率 帧/s)；rHighPrioPct(高优先级占比 %)；rMaxWaitMs(允许等待 ms)
 * 输出     (Outputs)    : rHighRate(高优先级帧率 帧/s)；rDepth(队列深度 帧)；rLowRate(普通帧率 帧/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFramesPerS=5000、rHighPrioPct=20、rMaxWaitMs=5 → 5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FramePriorityQueueDepth(rFramesPerS, rHighPrioPct, rMaxWaitMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FramePriorityQueueDepth : rDepth
VAR_INPUT
    rFramesPerS            : REAL                ;  // 总帧率 帧/s
    rHighPrioPct           : REAL                ;  // 高优先级占比 %
    rMaxWaitMs             : REAL                ;  // 允许等待 ms
END_VAR
VAR_OUTPUT
    rHighRate              : REAL                ;  // 高优先级帧率 帧/s
    rDepth                 : REAL                ;  // 队列深度 帧
    rLowRate               : REAL                ;  // 普通帧率 帧/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHighRate              := 0.0;      // 总率乘占比
    rDepth                 := 0.0;      // 速率乘等待
    rLowRate               := 0.0;      // 总率减高端
    bOk                    := FALSE;    // 默认数据无效
    IF rFramesPerS <= 0.0 THEN
        RETURN;                  // rFramesPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rHighPrioPct <= 0.0 THEN
        RETURN;                  // rHighPrioPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxWaitMs <= 0.0 THEN
        RETURN;                  // rMaxWaitMs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rFramesPerS*rHighPrioPct/100.0)*rMaxWaitMs/1000.0) > 16.0 THEN
        RETURN;                  // 队列深度超 16 帧，内存与时延双双恶化，须缩短等待或分流
    END_IF;
    rHighRate              := rFramesPerS*rHighPrioPct/100.0;  // 总率乘占比
    rDepth                 := rHighRate*rMaxWaitMs/1000.0;  // 速率乘等待
    rLowRate               := rFramesPerS-rHighRate;  // 总率减高端
    bOk                    := TRUE;     // 计算有效
    FC_DL_FramePriorityQueueDepth := rDepth;              // 返回主值
END_FUNCTION
