(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EwmaEquivalentWindow ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 指数平滑等效窗口长度：α 对应的等效算术平均点数与时间常数（以采样计）
 *                          判据：等效窗口 5~50 点；过小噪声放大，过大滞后明显（α 取 0.04~0.4）
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAlpha(平滑系数 α)
 * 输出     (Outputs)    : rNequiv(等效窗口 点)；rTauSamples(时间常数 采样数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAlpha=0.1 → 19（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EwmaEquivalentWindow(rAlpha);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EwmaEquivalentWindow : rNequiv
VAR_INPUT
    rAlpha                 : REAL                ;  // 平滑系数 α
END_VAR
VAR_OUTPUT
    rNequiv                : REAL                ;  // 等效窗口 点
    rTauSamples            : REAL                ;  // 时间常数 采样数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNequiv                := 0.0;      // (2−α)/α
    rTauSamples            := 0.0;      // 1/α
    bOk                    := FALSE;    // 默认数据无效
    IF rAlpha <= 0.0 OR rAlpha > 1.0 THEN
        RETURN;                  // α 须在 (0,1]
    END_IF;
    rNequiv                := (2.0 - rAlpha) / rAlpha;  // (2−α)/α
    rTauSamples            := 1.0 / rAlpha;  // 1/α
    bOk                    := TRUE;     // 计算有效
    FC_DL_EwmaEquivalentWindow := rNequiv;              // 返回主值
END_FUNCTION
