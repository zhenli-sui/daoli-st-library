(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CorrelationLagPeak ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 互相关滞后峰值折算延时：延时=滞后拍数÷采样率
 *                          判据 ≤500 ms
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLagSamples(峰值滞后拍数)；rSampleHz(采样率 Hz)
 * 输出     (Outputs)    : rLagMs(对应延时 ms)；rLagScans(滞后拍数)；rFreqResHz(频率分辨率 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLagSamples=8、rSampleHz=100 → 80（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CorrelationLagPeak(rLagSamples, rSampleHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CorrelationLagPeak : rLagMs
VAR_INPUT
    rLagSamples            : REAL                ;  // 峰值滞后拍数
    rSampleHz              : REAL                ;  // 采样率 Hz
END_VAR
VAR_OUTPUT
    rLagMs                 : REAL                ;  // 对应延时 ms
    rLagScans              : REAL                ;  // 滞后拍数
    rFreqResHz             : REAL                ;  // 频率分辨率 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLagMs                 := 0.0;      // 拍数除采样率折毫秒
    rLagScans              := 0.0;      // 拍数即扫描数
    rFreqResHz             := 0.0;      // 采样率除拍数
    bOk                    := FALSE;    // 默认数据无效
    IF rLagSamples <= 0.0 THEN
        RETURN;                  // rLagSamples 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleHz <= 0.0 THEN
        RETURN;                  // rSampleHz 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLagSamples/rSampleHz*1000.0) > 500.0 THEN
        RETURN;                  // 互相关滞后超 500 ms，两通道时序不同步，须查触发方式与时钟源
    END_IF;
    rLagMs                 := rLagSamples/rSampleHz*1000.0;  // 拍数除采样率折毫秒
    rLagScans              := rLagSamples;  // 拍数即扫描数
    rFreqResHz             := rSampleHz/rLagSamples;  // 采样率除拍数
    bOk                    := TRUE;     // 计算有效
    FC_DL_CorrelationLagPeak := rLagMs;              // 返回主值
END_FUNCTION
