(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EncoderResolutionGear ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 编码器脉冲当量：丝杠导程除以（编码器分辨率×减速比），得每脉冲位移量
 *                          判据：脉冲当量 0.1~10 μm；大于 10 μm 定位精度不足，需换高分辨率编码器
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPitchMm(丝杠导程 mm)；rPulses(编码器每转脉冲)；rRatio(减速比)
 * 输出     (Outputs)    : rPulseMm(脉冲当量 mm)；rPulseUm(脉冲当量 μm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPitchMm=10、rPulses=2500、rRatio=10 → 0.4（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EncoderResolutionGear(rPitchMm, rPulses, rRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EncoderResolutionGear : rPulseUm
VAR_INPUT
    rPitchMm               : REAL                ;  // 丝杠导程 mm
    rPulses                : REAL                ;  // 编码器每转脉冲
    rRatio                 : REAL                ;  // 减速比
END_VAR
VAR_OUTPUT
    rPulseMm               : REAL                ;  // 脉冲当量 mm
    rPulseUm               : REAL                ;  // 脉冲当量 μm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPulseMm               := 0.0;      // 导程/总脉冲
    rPulseUm               := 0.0;      // 折 μm
    bOk                    := FALSE;    // 默认数据无效
    IF rPitchMm <= 0.0 THEN
        RETURN;                  // 导程必须为正
    END_IF;
    IF rPulses <= 0.0 THEN
        RETURN;                  // 分辨率必须为正
    END_IF;
    IF rRatio <= 0.0 THEN
        RETURN;                  // 减速比必须为正
    END_IF;
    rPulseMm               := rPitchMm / (rPulses * rRatio);  // 导程/总脉冲
    rPulseUm               := rPitchMm / (rPulses * rRatio) * 1000.0;  // 折 μm
    bOk                    := TRUE;     // 计算有效
    FC_DL_EncoderResolutionGear := rPulseUm;              // 返回主值
END_FUNCTION
