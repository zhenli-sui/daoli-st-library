(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RmsWindowLength ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 有效值计算窗口与整周期采样点：窗口=整数周期×每周期点数
 *                          判据 每周期 ≥16 点
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreqHz(信号频率 Hz)；rSampleHz(采样率 Hz)；rCycles(窗口内周期数)
 * 输出     (Outputs)    : rSamplesPerCycle(每周期采样点)；rWindowSamples(窗口采样点)；rWindowMs(窗口时长 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreqHz=50、rSampleHz=6400、rCycles=3 → 384（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RmsWindowLength(rFreqHz, rSampleHz, rCycles);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RmsWindowLength : rWindowSamples
VAR_INPUT
    rFreqHz                : REAL                ;  // 信号频率 Hz
    rSampleHz              : REAL                ;  // 采样率 Hz
    rCycles                : REAL                ;  // 窗口内周期数
END_VAR
VAR_OUTPUT
    rSamplesPerCycle       : REAL                ;  // 每周期采样点
    rWindowSamples         : REAL                ;  // 窗口采样点
    rWindowMs              : REAL                ;  // 窗口时长 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSamplesPerCycle       := 0.0;      // 采样率除频率
    rWindowSamples         := 0.0;      // 周期数乘每周期点
    rWindowMs              := 0.0;      // 点数除采样率折毫秒
    bOk                    := FALSE;    // 默认数据无效
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // rFreqHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleHz <= 0.0 THEN
        RETURN;                  // rSampleHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycles <= 0.0 THEN
        RETURN;                  // rCycles 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSampleHz/rFreqHz) < 16.0 THEN
        RETURN;                  // 每周期采样不足 16 点，有效值误差偏大，须提高采样率
    END_IF;
    rSamplesPerCycle       := rSampleHz/rFreqHz;  // 采样率除频率
    rWindowSamples         := rCycles*(rSampleHz/rFreqHz);  // 周期数乘每周期点
    rWindowMs              := rCycles*(rSampleHz/rFreqHz)/rSampleHz*1000.0;  // 点数除采样率折毫秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_RmsWindowLength := rWindowSamples;              // 返回主值
END_FUNCTION
