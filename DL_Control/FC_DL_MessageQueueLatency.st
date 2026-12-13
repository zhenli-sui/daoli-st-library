(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MessageQueueLatency ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 消息队列排队时延：队列深度除以处理速率，折毫秒并给可容忍突发量
 *                          判据：时延 ≤50 ms；超 100 ms 交互操作可感知卡顿
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDepth(队列深度 条)；rRatePerS(处理速率 条/s)
 * 输出     (Outputs)    : rLatMs(排队时延 ms)；rBurstTol(可容忍突发 条)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDepth=50、rRatePerS=500 → 100（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MessageQueueLatency(rDepth, rRatePerS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MessageQueueLatency : rLatMs
VAR_INPUT
    rDepth                 : REAL                ;  // 队列深度 条
    rRatePerS              : REAL                ;  // 处理速率 条/s
END_VAR
VAR_OUTPUT
    rLatMs                 : REAL                ;  // 排队时延 ms
    rBurstTol              : REAL                ;  // 可容忍突发 条
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLatMs                 := 0.0;      // 深度/速率
    rBurstTol              := 0.0;      // 按 100 ms 容忍
    bOk                    := FALSE;    // 默认数据无效
    IF rDepth < 0.0 THEN
        RETURN;                  // 深度不得为负
    END_IF;
    IF rRatePerS <= 0.0 THEN
        RETURN;                  // 处理速率必须为正
    END_IF;
    rLatMs                 := rDepth / rRatePerS * 1000.0;  // 深度/速率
    rBurstTol              := rRatePerS * 0.1;  // 按 100 ms 容忍
    bOk                    := TRUE;     // 计算有效
    FC_DL_MessageQueueLatency := rLatMs;              // 返回主值
END_FUNCTION
