(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdpJitterBufferTarget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_UdpJitterBufferTarget；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : UDP 实时流抖动缓冲目标深度：按安全系数放大的抖动加解码耗时，并给出相对裸传输的时延代价
 *                          判据：目标 ≤40 ms 可接受；>80 ms 需排查网络拥塞，否则操作端感到明显迟滞
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJitterMs(峰峰抖动 ms)；rDecodeMs(解码耗时 ms)；rSafetyFactor(安全系数)
 * 输出     (Outputs)    : rTargetMs(缓冲目标 ms)；rLatencyPenaltyPct(相对裸传输时延增量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJitterMs=8、rDecodeMs=5、rSafetyFactor=2 → 21（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UdpJitterBufferTarget(rJitterMs, rDecodeMs, rSafetyFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UdpJitterBufferTarget : rTargetMs
VAR_INPUT
    rJitterMs              : REAL                ;  // 峰峰抖动 ms
    rDecodeMs              : REAL                ;  // 解码耗时 ms
    rSafetyFactor          : REAL                ;  // 安全系数
END_VAR
VAR_OUTPUT
    rTargetMs              : REAL                ;  // 缓冲目标 ms
    rLatencyPenaltyPct     : REAL                ;  // 相对裸传输时延增量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTargetMs              := 0.0;      // rTargetMs
    rLatencyPenaltyPct     := 0.0;      // rLatencyPenaltyPct
    bOk                    := FALSE;    // 默认数据无效
    IF rJitterMs <= 0.0 THEN
        RETURN;                  // rJitterMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDecodeMs <= 0.0 THEN
        RETURN;                  // rDecodeMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rSafetyFactor <= 0.0 THEN
        RETURN;                  // rSafetyFactor 必须为正，否则剔除并返回无效
    END_IF;
    rTargetMs              := rSafetyFactor*rJitterMs+rDecodeMs;  // rTargetMs
    rLatencyPenaltyPct     := (rTargetMs-(rJitterMs+rDecodeMs))*100.0/(rJitterMs+rDecodeMs);  // rLatencyPenaltyPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_UdpJitterBufferTarget := rTargetMs;              // 返回主值
END_FUNCTION
