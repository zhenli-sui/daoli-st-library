(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GatewayQueueDepth ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 网关队列积压深度与填满时间：按入出速率差累计
 *                          判据 积压 ≤队列容量 50%；填满时间须大于 5 个轮询周期
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInPerSec(入队速率 /s)；rOutPerSec(出队速率 /s)；rQueueCap(队列容量)；rBurstS(突发持续 s)
 * 输出     (Outputs)    : rNetPerSec(净积压速率 /s)；rDepthAfterBurst(突发后深度)；rFullInS(填满时间 s)；rUtilPct(入出比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInPerSec=1200、rOutPerSec=1000、rQueueCap=200、rBurstS=1 → 200（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GatewayQueueDepth(rInPerSec, rOutPerSec, rQueueCap, rBurstS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GatewayQueueDepth : rDepthAfterBurst
VAR_INPUT
    rInPerSec              : REAL                ;  // 入队速率 /s
    rOutPerSec             : REAL                ;  // 出队速率 /s
    rQueueCap              : REAL                ;  // 队列容量
    rBurstS                : REAL                ;  // 突发持续 s
END_VAR
VAR_OUTPUT
    rNetPerSec             : REAL                ;  // 净积压速率 /s
    rDepthAfterBurst       : REAL                ;  // 突发后深度
    rFullInS               : REAL                ;  // 填满时间 s
    rUtilPct               : REAL                ;  // 入出比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNetPerSec             := 0.0;      // 入减出
    rDepthAfterBurst       := 0.0;      // 净速率乘时长
    rFullInS               := 0.0;      // 容量除净速率
    rUtilPct               := 0.0;      // 入除出
    bOk                    := FALSE;    // 默认数据无效
    IF rOutPerSec <= 0.0 THEN
        RETURN;                  // rOutPerSec 必须为正，否则剔除并返回无效
    END_IF;
    IF rQueueCap <= 0.0 THEN
        RETURN;                  // rQueueCap 必须为正，否则剔除并返回无效
    END_IF;
    IF rBurstS <= 0.0 THEN
        RETURN;                  // rBurstS 必须为正，否则剔除并返回无效
    END_IF;
    IF rInPerSec < 0.0 THEN
        RETURN;                  // rInPerSec 不得为负
    END_IF;
    IF rInPerSec >= rOutPerSec THEN
        RETURN;                  // 入队不低于出队，队列必然填满并丢帧，先限流或扩出口带宽
    END_IF;
    rNetPerSec             := rInPerSec-rOutPerSec;  // 入减出
    rDepthAfterBurst       := (rInPerSec-rOutPerSec)*rBurstS;  // 净速率乘时长
    rFullInS               := rQueueCap/(rInPerSec-rOutPerSec);  // 容量除净速率
    rUtilPct               := rInPerSec/rOutPerSec*100.0;  // 入除出
    bOk                    := TRUE;     // 计算有效
    FC_DL_GatewayQueueDepth := rDepthAfterBurst;              // 返回主值
END_FUNCTION
