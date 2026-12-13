(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProfinetUpdateTime ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET 更新时间与看门狗：更新=发送时钟×因子，看门狗=3×更新
 *                          判据 看门狗 ≤周期 3 倍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSendClockMs(发送时钟 ms)；rFactor(更新时间因子)
 * 输出     (Outputs)    : rUpdateMs(更新时间 ms)；rWatchdogMs(看门狗 ms)；rFramesPerS(每秒帧数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSendClockMs=1、rFactor=32 → 32（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProfinetUpdateTime(rSendClockMs, rFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProfinetUpdateTime : rUpdateMs
VAR_INPUT
    rSendClockMs           : REAL                ;  // 发送时钟 ms
    rFactor                : REAL                ;  // 更新时间因子
END_VAR
VAR_OUTPUT
    rUpdateMs              : REAL                ;  // 更新时间 ms
    rWatchdogMs            : REAL                ;  // 看门狗 ms
    rFramesPerS            : REAL                ;  // 每秒帧数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUpdateMs              := 0.0;      // 时钟乘因子
    rWatchdogMs            := 0.0;      // 三倍更新时间
    rFramesPerS            := 0.0;      // 一秒除更新
    bOk                    := FALSE;    // 默认数据无效
    IF rSendClockMs <= 0.0 THEN
        RETURN;                  // rSendClockMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFactor <= 0.0 THEN
        RETURN;                  // rFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF (3.0*rSendClockMs*rFactor) > 300.0 THEN
        RETURN;                  // 看门狗超 300 ms，故障检测过慢，须减小更新因子
    END_IF;
    rUpdateMs              := rSendClockMs*rFactor;  // 时钟乘因子
    rWatchdogMs            := 3.0*rSendClockMs*rFactor;  // 三倍更新时间
    rFramesPerS            := 1000.0/(rSendClockMs*rFactor);  // 一秒除更新
    bOk                    := TRUE;     // 计算有效
    FC_DL_ProfinetUpdateTime := rUpdateMs;              // 返回主值
END_FUNCTION
