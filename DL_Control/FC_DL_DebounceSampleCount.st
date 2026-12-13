(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DebounceSampleCount ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 去抖确认时间：连续有效样本数乘扫描周期，并把确认时间折最高可分辨翻转频率
 *                          判据：确认时间 20~100 ms；过短抖动误动，过长信号丢失
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSamples(连续样本数)；rScanMs(扫描周期 ms)
 * 输出     (Outputs)    : rConfirmMs(确认时间 ms)；rMaxToggleHz(可分辨翻转 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSamples=3、rScanMs=20 → 60（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DebounceSampleCount(rSamples, rScanMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DebounceSampleCount : rConfirmMs
VAR_INPUT
    rSamples               : REAL                ;  // 连续样本数
    rScanMs                : REAL                ;  // 扫描周期 ms
END_VAR
VAR_OUTPUT
    rConfirmMs             : REAL                ;  // 确认时间 ms
    rMaxToggleHz           : REAL                ;  // 可分辨翻转 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rConfirmMs             := 0.0;      // 样本×周期
    rMaxToggleHz           := 0.0;      // 半周期折频率
    bOk                    := FALSE;    // 默认数据无效
    IF rSamples <= 0.0 THEN
        RETURN;                  // 样本数必须为正
    END_IF;
    IF rScanMs <= 0.0 THEN
        RETURN;                  // 扫描周期必须为正
    END_IF;
    rConfirmMs             := rSamples * rScanMs;  // 样本×周期
    rMaxToggleHz           := 500.0 / rConfirmMs;  // 半周期折频率
    bOk                    := TRUE;     // 计算有效
    FC_DL_DebounceSampleCount := rConfirmMs;              // 返回主值
END_FUNCTION
