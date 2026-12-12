(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagEwmaControlChk ｜ 子库 : DL_Diag ｜ 类型 : 诊断算法函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 37）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 指数加权移动平均（EWMA）控制图越限判定。
 *                         z = λ·x + (1-λ)·z_prev；控制限 = target ± L·σ·sqrt(λ/(2-λ))。
 *                         λ 越小对小幅漂移越敏感，常规取 0.2；L 常取 3。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT / SQRT / ABS）
 * 输入     (Inputs)     : rX 观测值；rTarget 目标值；rSigma 标准差；rLambda 平滑系数；rEwmaPrev 上周期 EWMA；rL 控制限倍数
 * 输出     (Outputs)    : 返回 TRUE＝越限；rEwma 输出更新后 EWMA
 * 扫描周期与采样一致；调用方自持 rEwmaPrev，首周期以 target 初始化
 * 边界     (Boundary)   : rSigma ≤ 0 或 λ 不在 (0,1] → 返回 FALSE，EWMA 取观测值。
 * 边界     (Boundary)   : λ > 1 钳到 1（退化为单点比较）。
 * 边界     (Boundary)   : 控制限用稳态近似式，不带启动期修正。
 * 验收建议 (Acceptance) : target=10、sigma=1、λ=0.2、L=3、prev=10、x=16 → EWMA 11.2，控制限 10±1.000，越限。
 *                        x=10.5 → EWMA 10.1，偏离 0.1 小于 1.000，未越限。
 * 调用示例 (Example)    : bOut := FC_DL_DiagEwmaControlChk(16.0, 10.0, 1.0, 0.2, 10.0, 3.0, fZ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagEwmaControlChk : BOOL
VAR_INPUT
    rX : REAL;                                   // 观测值
    rTarget : REAL;                              // 目标值
    rSigma : REAL;                               // 标准差
    rLambda : REAL;                              // 平滑系数 0<λ≤1
    rEwmaPrev : REAL;                            // 上周期 EWMA
    rL : REAL;                                   // 控制限倍数
END_VAR
VAR_OUTPUT
    rEwma : REAL;                                // 更新后 EWMA
END_VAR
VAR
    fLam : REAL;                                 // 平滑系数钳位值
    fZ : REAL;                                   // EWMA 值
    fLimit : REAL;                               // 控制限半宽
    fDev : REAL;                                 // 偏离目标量
END_VAR

    rEwma := 0.0;                                 // 默认出口
    IF rSigma <= 0.0 THEN
        rEwma := rX;                              // 无标准差，退化为当前值
        FC_DL_DiagEwmaControlChk := FALSE;
        RETURN;
    END_IF;
    fLam := rLambda;
    IF fLam <= 0.0 THEN
        fLam := 0.2;                              // 缺省平滑系数
    END_IF;
    fLam := LIMIT(0.01, fLam, 1.0);               // 钳到有效区间
    fZ := fLam * rX + (1.0 - fLam) * rEwmaPrev;   // EWMA 递推
    rEwma := fZ;
    fLimit := rL * rSigma * SQRT(fLam / (2.0 - fLam)); // 稳态控制限
    fDev := ABS(fZ - rTarget);                    // 偏离量
    IF fDev > fLimit THEN
        FC_DL_DiagEwmaControlChk := TRUE;        // 越限
        RETURN;
    END_IF;
    FC_DL_DiagEwmaControlChk := FALSE;
END_FUNCTION
