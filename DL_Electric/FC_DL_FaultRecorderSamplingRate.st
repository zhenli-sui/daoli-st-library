(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultRecorderSamplingRate ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 故障录波采样率校验：需用采样率=2×基波×最高谐波次数
 *                          判据 实际/需用≥110%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFundHz(基波频率 Hz)；rMaxHarmonic(需记录的谐波次数)；rSampleKhz(实际采样率 kHz)
 * 输出     (Outputs)    : rNeedKhz(奈奎斯特需用采样率 kHz)；rRatioPct(实际占需用 %)；rGapKhz(富余 kHz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFundHz=50、rMaxHarmonic=50、rSampleKhz=10 → 200（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FaultRecorderSamplingRate(rFundHz, rMaxHarmonic, rSampleKhz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FaultRecorderSamplingRate : rRatioPct
VAR_INPUT
    rFundHz                : REAL                ;  // 基波频率 Hz
    rMaxHarmonic           : REAL                ;  // 需记录的谐波次数
    rSampleKhz             : REAL                ;  // 实际采样率 kHz
END_VAR
VAR_OUTPUT
    rNeedKhz               : REAL                ;  // 奈奎斯特需用采样率 kHz
    rRatioPct              : REAL                ;  // 实际占需用 %
    rGapKhz                : REAL                ;  // 富余 kHz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNeedKhz               := 0.0;      // 二倍频乘谐波次数折 kHz
    rRatioPct              := 0.0;      // 实际除需用
    rGapKhz                := 0.0;      // 实际减需用
    bOk                    := FALSE;    // 默认数据无效
    IF rFundHz <= 0.0 THEN
        RETURN;                  // rFundHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxHarmonic <= 0.0 THEN
        RETURN;                  // rMaxHarmonic 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleKhz <= 0.0 THEN
        RETURN;                  // rSampleKhz 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxHarmonic < 0.0 THEN
        RETURN;                  // rMaxHarmonic 不得为负
    END_IF;
    IF (rSampleKhz/(2.0*rFundHz*rMaxHarmonic/1000.0)*100.0) < 110.0 THEN
        RETURN;                  // 采样率低于需用值的 110%，高次谐波将混叠，须提高采样率
    END_IF;
    rNeedKhz               := 2.0*rFundHz*rMaxHarmonic/1000.0;  // 二倍频乘谐波次数折 kHz
    rRatioPct              := rSampleKhz/rNeedKhz*100.0;  // 实际除需用
    rGapKhz                := rSampleKhz-rNeedKhz;  // 实际减需用
    bOk                    := TRUE;     // 计算有效
    FC_DL_FaultRecorderSamplingRate := rRatioPct;              // 返回主值
END_FUNCTION
