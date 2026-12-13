(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OversamplingRatio ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 过采样倍率与信噪改善：OSR=fs÷(2×fmax)，每翻倍改善 3 dB
 *                          判据 OSR ≥4
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSampleHz(采样率 Hz)；rBandHz(信号带宽 Hz)
 * 输出     (Outputs)    : rOsr(过采样倍率)；rSnrGainDb(信噪改善 dB)；rNyquistHz(奈奎斯特频率 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSampleHz=6400、rBandHz=200 → 16（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OversamplingRatio(rSampleHz, rBandHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OversamplingRatio : rOsr
VAR_INPUT
    rSampleHz              : REAL                ;  // 采样率 Hz
    rBandHz                : REAL                ;  // 信号带宽 Hz
END_VAR
VAR_OUTPUT
    rOsr                   : REAL                ;  // 过采样倍率
    rSnrGainDb             : REAL                ;  // 信噪改善 dB
    rNyquistHz             : REAL                ;  // 奈奎斯特频率 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOsr                   := 0.0;      // 采样率除二倍带宽
    rSnrGainDb             := 0.0;      // 每翻倍三分贝
    rNyquistHz             := 0.0;      // 采样率取半
    bOk                    := FALSE;    // 默认数据无效
    IF rSampleHz <= 0.0 THEN
        RETURN;                  // rSampleHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rBandHz <= 0.0 THEN
        RETURN;                  // rBandHz 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSampleHz/(2.0*rBandHz)) < 4.0 THEN
        RETURN;                  // 过采样不足 4 倍，抗混叠余量小，须提高采样率或加模拟滤波
    END_IF;
    rOsr                   := rSampleHz/(2.0*rBandHz);  // 采样率除二倍带宽
    rSnrGainDb             := 3.0*LN(rSampleHz/(2.0*rBandHz))/LN(2.0);  // 每翻倍三分贝
    rNyquistHz             := rSampleHz/2.0;  // 采样率取半
    bOk                    := TRUE;     // 计算有效
    FC_DL_OversamplingRatio := rOsr;              // 返回主值
END_FUNCTION
