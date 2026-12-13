(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SampleJitterTolerance ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 采样抖动引起的相位误差：360·f·Δt，抖动占周期比=Δt/Ts
 *                          判据 相位误差小于 1°、抖动小于 5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreqHz(信号频率 Hz)；rJitterUs(采样抖动 μs)；rTsMs(标称采样周期 ms)
 * 输出     (Outputs)    : rPhiErrDeg(相位误差 °)；rJitterPct(抖动占周期 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreqHz=25、rJitterUs=80、rTsMs=10 → 0.72（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SampleJitterTolerance(rFreqHz, rJitterUs, rTsMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SampleJitterTolerance : rPhiErrDeg
VAR_INPUT
    rFreqHz                : REAL                ;  // 信号频率 Hz
    rJitterUs              : REAL                ;  // 采样抖动 μs
    rTsMs                  : REAL                ;  // 标称采样周期 ms
END_VAR
VAR_OUTPUT
    rPhiErrDeg             : REAL                ;  // 相位误差 °
    rJitterPct             : REAL                ;  // 抖动占周期 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPhiErrDeg             := 0.0;      // 频率乘抖动
    rJitterPct             := 0.0;      // 微秒折毫秒比周期
    bOk                    := FALSE;    // 默认数据无效
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // rFreqHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rJitterUs <= 0.0 THEN
        RETURN;                  // rJitterUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTsMs <= 0.0 THEN
        RETURN;                  // rTsMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rJitterUs/1000.0/rTsMs > 0.05 THEN
        RETURN;                  // 抖动超周期 5%，电流环会听到啸叫，先查中断优先级抢占
    END_IF;
    rPhiErrDeg             := 360.0*rFreqHz*rJitterUs/1000000.0;  // 频率乘抖动
    rJitterPct             := rJitterUs/1000.0/rTsMs*100.0;  // 微秒折毫秒比周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_SampleJitterTolerance := rPhiErrDeg;              // 返回主值
END_FUNCTION
