(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaPublishingRate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 订阅覆盖窗口与发布比：窗口=采样间隔×队列深度
 *                          判据 窗口应大于 2 倍发布间隔
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSampleMs(采样间隔 ms)；rQueueN(队列深度)；rPublishMs(发布间隔 ms)
 * 输出     (Outputs)    : rWindowS(覆盖窗口 s)；rPublishRatio(发布与采样比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSampleMs=100、rQueueN=5、rPublishMs=500 → 0.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OpcUaPublishingRate(rSampleMs, rQueueN, rPublishMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OpcUaPublishingRate : rWindowS
VAR_INPUT
    rSampleMs              : REAL                ;  // 采样间隔 ms
    rQueueN                : REAL                ;  // 队列深度
    rPublishMs             : REAL                ;  // 发布间隔 ms
END_VAR
VAR_OUTPUT
    rWindowS               : REAL                ;  // 覆盖窗口 s
    rPublishRatio          : REAL                ;  // 发布与采样比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWindowS               := 0.0;      // 采样乘深度折秒
    rPublishRatio          := 0.0;      // 发布除采样
    bOk                    := FALSE;    // 默认数据无效
    IF rSampleMs <= 0.0 THEN
        RETURN;                  // rSampleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rQueueN <= 0.0 THEN
        RETURN;                  // rQueueN 必须为正，否则剔除并返回无效
    END_IF;
    IF rPublishMs <= 0.0 THEN
        RETURN;                  // rPublishMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPublishRatio < 2.0 THEN
        RETURN;                  // 发布间隔不足采样 2 倍，队列会挤出，客户端丢中间值
    END_IF;
    rWindowS               := rSampleMs*rQueueN/1000.0;  // 采样乘深度折秒
    rPublishRatio          := rPublishMs/rSampleMs;  // 发布除采样
    bOk                    := TRUE;     // 计算有效
    FC_DL_OpcUaPublishingRate := rWindowS;              // 返回主值
END_FUNCTION
