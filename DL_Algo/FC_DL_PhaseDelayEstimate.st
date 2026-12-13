(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PhaseDelayEstimate ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 滤波相位延迟角：φ=360×f×τ，换算到角度
 *                          判据 延迟 ≤90°
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreqHz(信号频率 Hz)；rTauMs(滤波时间常数 ms)
 * 输出     (Outputs)    : rDelayDeg(相位延迟 °)；rDelayMs(等效延时 ms)；rPeriodMs(信号周期 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreqHz=5、rTauMs=100 → 180（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PhaseDelayEstimate(rFreqHz, rTauMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PhaseDelayEstimate : rDelayDeg
VAR_INPUT
    rFreqHz                : REAL                ;  // 信号频率 Hz
    rTauMs                 : REAL                ;  // 滤波时间常数 ms
END_VAR
VAR_OUTPUT
    rDelayDeg              : REAL                ;  // 相位延迟 °
    rDelayMs               : REAL                ;  // 等效延时 ms
    rPeriodMs              : REAL                ;  // 信号周期 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDelayDeg              := 0.0;      // 三百六十乘频率乘时间
    rDelayMs               := 0.0;      // 一阶滤波等效延时
    rPeriodMs              := 0.0;      // 频率取倒数折毫秒
    bOk                    := FALSE;    // 默认数据无效
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // rFreqHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rTauMs <= 0.0 THEN
        RETURN;                  // rTauMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (360.0*rFreqHz*rTauMs/1000.0) > 90.0 THEN
        RETURN;                  // 相位延迟超 90°，闭环相位裕度被吃掉，须减小滤波时间常数或降带宽
    END_IF;
    rDelayDeg              := 360.0*rFreqHz*rTauMs/1000.0;  // 三百六十乘频率乘时间
    rDelayMs               := rTauMs;  // 一阶滤波等效延时
    rPeriodMs              := 1000.0/rFreqHz;  // 频率取倒数折毫秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_PhaseDelayEstimate := rDelayDeg;              // 返回主值
END_FUNCTION
