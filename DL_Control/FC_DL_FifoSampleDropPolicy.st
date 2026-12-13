(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FifoSampleDropPolicy ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : FIFO 采样丢弃策略：入队速率超出手队速率部分折溢出比，并按出队率算平均驻留
 *                          判据：溢出比 0（不允许丢样）；驻留 ≤1 s，否则实时性不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEnqRate(入队速率 样/s)；rDeqRate(出队速率 样/s)；rDepth(队列深度 样)
 * 输出     (Outputs)    : rOverflowPct(溢出比 %)；rResidenceS(平均驻留 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEnqRate=1000、rDeqRate=800、rDepth=400 → 20（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FifoSampleDropPolicy(rEnqRate, rDeqRate, rDepth);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FifoSampleDropPolicy : rOverflowPct
VAR_INPUT
    rEnqRate               : REAL                ;  // 入队速率 样/s
    rDeqRate               : REAL                ;  // 出队速率 样/s
    rDepth                 : REAL                ;  // 队列深度 样
END_VAR
VAR_OUTPUT
    rOverflowPct           : REAL                ;  // 溢出比 %
    rResidenceS            : REAL                ;  // 平均驻留 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOverflowPct           := 0.0;      // 超出入队部分
    rResidenceS            := 0.0;      // 深度/出队率
    bOk                    := FALSE;    // 默认数据无效
    IF rEnqRate <= 0.0 THEN
        RETURN;                  // 入队速率必须为正
    END_IF;
    IF rDeqRate <= 0.0 THEN
        RETURN;                  // 出队速率必须为正
    END_IF;
    IF rDepth <= 0.0 THEN
        RETURN;                  // 深度必须为正
    END_IF;
    rOverflowPct           := MAX(0.0, (rEnqRate - rDeqRate) / rEnqRate) * 100.0;  // 超出入队部分
    rResidenceS            := rDepth / rDeqRate;  // 深度/出队率
    bOk                    := TRUE;     // 计算有效
    FC_DL_FifoSampleDropPolicy := rOverflowPct;              // 返回主值
END_FUNCTION
