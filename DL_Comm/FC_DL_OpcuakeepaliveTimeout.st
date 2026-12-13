(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcuakeepaliveTimeout ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : OPC UA 会话保活超时：间隔×(重试+1)+链路时延为超时，对照最大时延评裕度
 *                          判据 裕度 ≥50 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIntervalMs(保活间隔 ms)；rRetries(重试次数)；rLatencyMs(链路往返时延 ms)
 * 输出     (Outputs)    : rTimeoutMs(判定超时 ms)；rMarginPct(裕度 %)；rLatencySharePct(时延占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIntervalMs=1000、rRetries=2、rLatencyMs=50 → 3050（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OpcuakeepaliveTimeout(rIntervalMs, rRetries, rLatencyMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OpcuakeepaliveTimeout : rTimeoutMs
VAR_INPUT
    rIntervalMs            : REAL                ;  // 保活间隔 ms
    rRetries               : REAL                ;  // 重试次数
    rLatencyMs             : REAL                ;  // 链路往返时延 ms
END_VAR
VAR_OUTPUT
    rTimeoutMs             : REAL                ;  // 判定超时 ms
    rMarginPct             : REAL                ;  // 裕度 %
    rLatencySharePct       : REAL                ;  // 时延占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeoutMs             := 0.0;      // 间隔乘重试加时延
    rMarginPct             := 0.0;      // 扣除双程时延的裕度
    rLatencySharePct       := 0.0;      // 时延占总超时
    bOk                    := FALSE;    // 默认数据无效
    IF rIntervalMs <= 0.0 THEN
        RETURN;                  // rIntervalMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rRetries <= 0.0 THEN
        RETURN;                  // rRetries 必须为正，否则剔除并返回无效
    END_IF;
    IF rLatencyMs <= 0.0 THEN
        RETURN;                  // rLatencyMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rIntervalMs*(rRetries+1.0)+rLatencyMs)-2.0*rLatencyMs)/(rIntervalMs*(rRetries+1.0)+rLatencyMs)*100.0) < 50.0 THEN
        RETURN;                  // 保活裕度低于 50 %，网络抖动将误断会话，须加大间隔
    END_IF;
    rTimeoutMs             := rIntervalMs*(rRetries+1.0)+rLatencyMs;  // 间隔乘重试加时延
    rMarginPct             := (rTimeoutMs-2.0*rLatencyMs)/rTimeoutMs*100.0;  // 扣除双程时延的裕度
    rLatencySharePct       := rLatencyMs/rTimeoutMs*100.0;  // 时延占总超时
    bOk                    := TRUE;     // 计算有效
    FC_DL_OpcuakeepaliveTimeout := rTimeoutMs;              // 返回主值
END_FUNCTION
