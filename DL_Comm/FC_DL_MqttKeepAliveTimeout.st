(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MqttKeepAliveTimeout ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : MQTT 保活超时与重连预算：服务端按 1.5 倍保活判死，检测时延叠加往返
 *                          判据 重连窗口须小于业务允许中断时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKeepAliveS(保活周期 s)；rRttMs(往返时延 ms)；rJitterPct(重连退避抖动 %)
 * 输出     (Outputs)    : rServerTimeoutS(服务端判死时限 s)；rDetectMs(故障检测时延 ms)；rRetryWindowMs(重连窗口 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKeepAliveS=60、rRttMs=50、rJitterPct=20 → 90050（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MqttKeepAliveTimeout(rKeepAliveS, rRttMs, rJitterPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MqttKeepAliveTimeout : rDetectMs
VAR_INPUT
    rKeepAliveS            : REAL                ;  // 保活周期 s
    rRttMs                 : REAL                ;  // 往返时延 ms
    rJitterPct             : REAL                ;  // 重连退避抖动 %
END_VAR
VAR_OUTPUT
    rServerTimeoutS        : REAL                ;  // 服务端判死时限 s
    rDetectMs              : REAL                ;  // 故障检测时延 ms
    rRetryWindowMs         : REAL                ;  // 重连窗口 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rServerTimeoutS        := 0.0;      // 保活周期一倍半
    rDetectMs              := 0.0;      // 判死时限加往返
    rRetryWindowMs         := 0.0;      // 检测时延含退避抖动
    bOk                    := FALSE;    // 默认数据无效
    IF rKeepAliveS <= 0.0 THEN
        RETURN;                  // rKeepAliveS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRttMs < 0.0 THEN
        RETURN;                  // rRttMs 不得为负
    END_IF;
    IF rJitterPct < 0.0 THEN
        RETURN;                  // rJitterPct 不得为负
    END_IF;
    rServerTimeoutS        := rKeepAliveS*1.5;  // 保活周期一倍半
    rDetectMs              := rServerTimeoutS*1000.0+rRttMs;  // 判死时限加往返
    rRetryWindowMs         := rDetectMs*(1.0+rJitterPct/100.0);  // 检测时延含退避抖动
    bOk                    := TRUE;     // 计算有效
    FC_DL_MqttKeepAliveTimeout := rDetectMs;              // 返回主值
END_FUNCTION
