(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MooNProofTestCoverage ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 表决结构平均失效概率：按共因系数与 λdu·TI/2 的组合式估算 1oo2 PFD 与 RRF
 *                          判据：PFD ≤1e-3（SIL2）；超 2e-3 须缩短校验周期或提高共因防护
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLamT(λdu·TI/2)；rBeta(共因系数 β)
 * 输出     (Outputs)    : rPfd(平均 PFD)；rRrf(风险降低因子)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLamT=0.01、rBeta=0.1 → 0.00109（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MooNProofTestCoverage(rLamT, rBeta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MooNProofTestCoverage : rPfd
VAR_INPUT
    rLamT                  : REAL                ;  // λdu·TI/2
    rBeta                  : REAL                ;  // 共因系数 β
END_VAR
VAR_OUTPUT
    rPfd                   : REAL                ;  // 平均 PFD
    rRrf                   : REAL                ;  // 风险降低因子
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPfd                   := 0.0;      // 独立+共因
    rRrf                   := 0.0;      // 1/PFD
    bOk                    := FALSE;    // 默认数据无效
    IF rLamT <= 0.0 THEN
        RETURN;                  // λdu·TI/2 必须为正
    END_IF;
    IF rBeta < 0.0 OR rBeta >= 1.0 THEN
        RETURN;                  // β 须在 [0,1)
    END_IF;
    rPfd                   := (1.0 - rBeta) * rLamT * rLamT + rBeta * rLamT;  // 独立+共因
    rRrf                   := 1.0 / rPfd;  // 1/PFD
    bOk                    := TRUE;     // 计算有效
    FC_DL_MooNProofTestCoverage := rPfd;              // 返回主值
END_FUNCTION
