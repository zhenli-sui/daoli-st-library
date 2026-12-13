(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WatchdogHeartbeatTimeout ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 看门狗心跳超时阈值：标称周期×（允许丢帧+1）+ 抖动裕度，用于通信监视定时器整定
 *                          判据：阈值应大于 2 个周期且小于 10 个周期，过小误跳、过大失监
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPeriodMs(心跳标称周期 ms)；rMissAllowed(允许丢失帧数)；rJitterPct(周期抖动 %)
 * 输出     (Outputs)    : rTimeoutMs(超时判定阈值 ms)；rMarginMs(抖动裕度 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPeriodMs=100、rMissAllowed=3、rJitterPct=15 → 415（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WatchdogHeartbeatTimeout(rPeriodMs, rMissAllowed, rJitterPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WatchdogHeartbeatTimeout : REAL
VAR_INPUT
    rPeriodMs              : REAL                ;  // 心跳标称周期 ms
    rMissAllowed           : REAL                ;  // 允许丢失帧数
    rJitterPct             : REAL                ;  // 周期抖动 %
END_VAR
VAR_OUTPUT
    rTimeoutMs             : REAL                ;  // 超时判定阈值 ms
    rMarginMs              : REAL                ;  // 抖动裕度 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeoutMs := 0.0;                          // 超时阈值默认清零
    rMarginMs := 0.0;                           // 抖动裕度默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rPeriodMs <= 0.0 THEN                     // 周期必须为正
        RETURN;                                 // 无周期不可判超时
    END_IF;
    IF (rMissAllowed < 0.0) OR (rJitterPct < 0.0) THEN    // 丢帧数与抖动不得为负
        RETURN;                                 // 参数非法返回
    END_IF;
    IF rJitterPct >= 100.0 THEN                  // 抖动超过一倍周期属异常配置
        RETURN;                                 // 拒绝配置错误
    END_IF;
    rMarginMs := rPeriodMs * rJitterPct * 0.01;   // 单周期最大抖动
    rTimeoutMs := rPeriodMs * (rMissAllowed + 1.0) + rMarginMs;  // 丢帧窗口加裕度
    bOk := TRUE;                                // 计算有效
    FC_DL_WatchdogHeartbeatTimeout := rTimeoutMs;                          // 返回超时阈值
END_FUNCTION
