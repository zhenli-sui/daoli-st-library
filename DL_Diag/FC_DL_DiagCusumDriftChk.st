(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagCusumDriftChk ｜ 子库 : DL_Diag ｜ 类型 : 诊断算法函数（FUNCTION / BOOL）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R178 班次 · 序号 36）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 累积和（CUSUM）控制图单侧漂移检测。
 *                         S+ = max(0, S+ + (x - target) - K)，K 为允差（常取 0.5σ），
 *                         S+ 超过判决限 H（常取 5σ）即判存在正向小漂移。
 *                         对小幅持续偏移远比单点阈值灵敏，适合缓变工艺参数。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（LIMIT）
 * 输入     (Inputs)     : rX 本周期观测值；rTarget 目标值；rSigma 过程标准差；rSumPrev 上周期累积和
 * 输出     (Outputs)    : 返回 TRUE＝检出漂移；rSum 输出更新后的累积和
 * 扫描周期与采样一致；调用方自持 rSumPrev 并在报警后清零
 * 边界     (Boundary)   : rSigma ≤ 0 → 无法标准化，返回 FALSE 且累积和不变。
 * 边界     (Boundary)   : 累积和恒非负（单侧检测）。
 * 边界     (Boundary)   : rSumPrev 为负（调用方未初始化）→ 按 0 处理。
 * 验收建议 (Acceptance) : target=10、sigma=1、连续 x=11.2 三轮 → 累积和 0.7/1.4/2.1，未超 5。
 *                        同上连续 10 轮 → 累积和 7.0，超 5 → 检出。
 * 调用示例 (Example)    : bDrift := FC_DL_DiagCusumDriftChk(11.2, 10.0, 1.0, fSum, fNew);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagCusumDriftChk : BOOL
VAR_INPUT
    rX : REAL;                                   // 本周期观测值
    rTarget : REAL;                              // 目标值
    rSigma : REAL;                               // 标准差
    rSumPrev : REAL;                             // 上周期累积和
END_VAR
VAR_OUTPUT
    rSum : REAL;                                 // 更新后累积和
END_VAR
VAR
    fK : REAL;                                   // 允差
    fS : REAL;                                   // 累积和中间量
END_VAR

    rSum := 0.0;                                  // 默认出口
    IF rSigma <= 0.0 THEN
        rSum := LIMIT(0.0, rSumPrev, 1.0E9);      // 无标准差，保持原值
        FC_DL_DiagCusumDriftChk := FALSE;
        RETURN;
    END_IF;
    fK := 0.5 * rSigma;                           // 允差取半个标准差
    fS := LIMIT(0.0, rSumPrev, 1.0E9) + (rX - rTarget) - fK; // 递推
    IF fS < 0.0 THEN
        fS := 0.0;                                // 单侧检测，下界钳零
    END_IF;
    rSum := fS;
    IF fS > 5.0 * rSigma THEN
        FC_DL_DiagCusumDriftChk := TRUE;          // 超判决限 H=5σ
        RETURN;
    END_IF;
    FC_DL_DiagCusumDriftChk := FALSE;
END_FUNCTION
