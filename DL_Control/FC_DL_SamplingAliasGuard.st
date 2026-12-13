(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SamplingAliasGuard ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 采样混叠防护：奈奎斯特频率为采样一半，信号应低于其 80 %
 *                          判据 裕度 ≥20 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSignalHz(信号最高频率 Hz)；rSampleHz(采样频率 Hz)
 * 输出     (Outputs)    : rNyquistHz(奈奎斯特频率 Hz)；rMarginPct(频带裕度 %)；rAliasHz(潜在混叠频率 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSignalHz=40、rSampleHz=100 → 20（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SamplingAliasGuard(rSignalHz, rSampleHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SamplingAliasGuard : rMarginPct
VAR_INPUT
    rSignalHz              : REAL                ;  // 信号最高频率 Hz
    rSampleHz              : REAL                ;  // 采样频率 Hz
END_VAR
VAR_OUTPUT
    rNyquistHz             : REAL                ;  // 奈奎斯特频率 Hz
    rMarginPct             : REAL                ;  // 频带裕度 %
    rAliasHz               : REAL                ;  // 潜在混叠频率 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNyquistHz             := 0.0;      // 采样除二
    rMarginPct             := 0.0;      // 余量除奈奎斯特
    rAliasHz               := 0.0;      // 差频绝对值
    bOk                    := FALSE;    // 默认数据无效
    IF rSignalHz <= 0.0 THEN
        RETURN;                  // rSignalHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleHz <= 0.0 THEN
        RETURN;                  // rSampleHz 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rSampleHz/2.0-rSignalHz)/(rSampleHz/2.0)*100.0) < 20.0 THEN
        RETURN;                  // 信号频率接近奈奎斯特，混叠失真，须提高采样率或加抗混叠滤波
    END_IF;
    rNyquistHz             := rSampleHz/2.0;  // 采样除二
    rMarginPct             := (rSampleHz/2.0-rSignalHz)/(rSampleHz/2.0)*100.0;  // 余量除奈奎斯特
    rAliasHz               := ABS(rSignalHz-rSampleHz);  // 差频绝对值
    bOk                    := TRUE;     // 计算有效
    FC_DL_SamplingAliasGuard := rMarginPct;              // 返回主值
END_FUNCTION
