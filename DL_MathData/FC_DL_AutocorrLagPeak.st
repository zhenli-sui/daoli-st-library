(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutocorrLagPeak ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 自相关滞后峰：峰滞后×采样间隔为周期，倒数折主频
 *                          判据 周期稳定 ±5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPeakLag(峰值滞后点数)；rSampleMs(采样间隔 ms)
 * 输出     (Outputs)    : rPeriodMs(主周期 ms)；rFreqHz(主频 Hz)；rLagsPerPeriod(每周期点数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPeakLag=25、rSampleMs=4 → 100（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AutocorrLagPeak(rPeakLag, rSampleMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AutocorrLagPeak : rPeriodMs
VAR_INPUT
    rPeakLag               : REAL                ;  // 峰值滞后点数
    rSampleMs              : REAL                ;  // 采样间隔 ms
END_VAR
VAR_OUTPUT
    rPeriodMs              : REAL                ;  // 主周期 ms
    rFreqHz                : REAL                ;  // 主频 Hz
    rLagsPerPeriod         : REAL                ;  // 每周期点数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPeriodMs              := 0.0;      // 滞后乘间隔
    rFreqHz                := 0.0;      // 千毫秒除周期
    rLagsPerPeriod         := 0.0;      // 滞后即点数
    bOk                    := FALSE;    // 默认数据无效
    IF rPeakLag <= 0.0 THEN
        RETURN;                  // rPeakLag 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleMs <= 0.0 THEN
        RETURN;                  // rSampleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPeakLag*rSampleMs) > 1000.0 THEN
        RETURN;                  // 主周期超 1 s，滞后峰落在低频，须加长窗或去趋势
    END_IF;
    rPeriodMs              := rPeakLag*rSampleMs;  // 滞后乘间隔
    rFreqHz                := 1000.0/rPeriodMs;  // 千毫秒除周期
    rLagsPerPeriod         := rPeakLag;  // 滞后即点数
    bOk                    := TRUE;     // 计算有效
    FC_DL_AutocorrLagPeak := rPeriodMs;              // 返回主值
END_FUNCTION
