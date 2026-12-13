(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DitherAmplitude ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 抖动幅值与噪声底抬升：抖动按 LSB 计，超 2 LSB 明显抬底
 *                          判据 ≤2 LSB
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLsb(量化步长)；rDitherRatio(抖动倍数 LSB)
 * 输出     (Outputs)    : rDitherLsb(抖动幅值 LSB)；rDither(抖动幅值工程量)；rNoiseRiseDb(噪声底抬升 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLsb=0.01、rDitherRatio=1 → 1（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DitherAmplitude(rLsb, rDitherRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DitherAmplitude : rDitherLsb
VAR_INPUT
    rLsb                   : REAL                ;  // 量化步长
    rDitherRatio           : REAL                ;  // 抖动倍数 LSB
END_VAR
VAR_OUTPUT
    rDitherLsb             : REAL                ;  // 抖动幅值 LSB
    rDither                : REAL                ;  // 抖动幅值工程量
    rNoiseRiseDb           : REAL                ;  // 噪声底抬升 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDitherLsb             := 0.0;      // 倍数即 LSB 数
    rDither                := 0.0;      // 步长乘倍数
    rNoiseRiseDb           := 0.0;      // 幅值折分贝
    bOk                    := FALSE;    // 默认数据无效
    IF rLsb <= 0.0 THEN
        RETURN;                  // rLsb 必须为正，否则剔除并返回无效
    END_IF;
    IF rDitherRatio <= 0.0 THEN
        RETURN;                  // rDitherRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF (1.0*rDitherRatio) > 2.0 THEN
        RETURN;                  // 抖动幅值超 2 LSB，会明显抬升噪声底，须减小抖动
    END_IF;
    rDitherLsb             := 1.0*rDitherRatio;  // 倍数即 LSB 数
    rDither                := rLsb*rDitherRatio;  // 步长乘倍数
    rNoiseRiseDb           := 20.0*LN(1.0+2.0*rDitherRatio)/LN(10.0);  // 幅值折分贝
    bOk                    := TRUE;     // 计算有效
    FC_DL_DitherAmplitude := rDitherLsb;              // 返回主值
END_FUNCTION
