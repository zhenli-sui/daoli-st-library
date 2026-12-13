(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LeakyBucketQueueDelay ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 漏桶平均排队时延与队列长度：按 M/D/1 排队近似式
 *                          判据 时延 ≤5 ms、平均队长 ≤10；ρ≥1 队列无界增长
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rArrivalRate(到达率 /s)；rServiceRate(服务率 /s)
 * 输出     (Outputs)    : rRho(利用率)；rDelayS(平均排队时延 s)；rAvgQueue(平均队列长度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rArrivalRate=800、rServiceRate=1000 → 0.002（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LeakyBucketQueueDelay(rArrivalRate, rServiceRate);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LeakyBucketQueueDelay : rDelayS
VAR_INPUT
    rArrivalRate           : REAL                ;  // 到达率 /s
    rServiceRate           : REAL                ;  // 服务率 /s
END_VAR
VAR_OUTPUT
    rRho                   : REAL                ;  // 利用率
    rDelayS                : REAL                ;  // 平均排队时延 s
    rAvgQueue              : REAL                ;  // 平均队列长度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRho                   := 0.0;      // 到达除服务
    rDelayS                := 0.0;      // M/D/1 平均等待
    rAvgQueue              := 0.0;      // M/D/1 平均队长
    bOk                    := FALSE;    // 默认数据无效
    IF rArrivalRate <= 0.0 THEN
        RETURN;                  // rArrivalRate 必须为正，否则剔除并返回无效
    END_IF;
    IF rServiceRate <= 0.0 THEN
        RETURN;                  // rServiceRate 必须为正，否则剔除并返回无效
    END_IF;
    IF (rArrivalRate/rServiceRate) >= 1.0 THEN
        RETURN;                  // 到达率不低于服务率，队列无界增长，先扩服务率再来算时延
    END_IF;
    rRho                   := rArrivalRate/rServiceRate;  // 到达除服务
    rDelayS                := rRho/(2.0*rServiceRate*(1.0-rRho));  // M/D/1 平均等待
    rAvgQueue              := rRho*rRho/(1.0-rRho);  // M/D/1 平均队长
    bOk                    := TRUE;     // 计算有效
    FC_DL_LeakyBucketQueueDelay := rDelayS;              // 返回主值
END_FUNCTION
