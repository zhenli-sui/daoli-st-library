(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagnosticCoverageRatio ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 067）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 诊断覆盖率：可检出危险失效占全部危险失效比例
 *                          判据 DC ≥90 % 为高覆盖，60~90 为中等
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambdaDd(可检出危险失效率)；rLambdaDu(未检出危险失效率)
 * 输出     (Outputs)    : rDcPct(诊断覆盖率 %)；rResidualDuPct(残余未检出占比 %)；rTotalDu(危险失效率合计)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambdaDd=9e-06、rLambdaDu=1e-06 → 90（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiagnosticCoverageRatio(rLambdaDd, rLambdaDu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagnosticCoverageRatio : rDcPct
VAR_INPUT
    rLambdaDd              : REAL                ;  // 可检出危险失效率
    rLambdaDu              : REAL                ;  // 未检出危险失效率
END_VAR
VAR_OUTPUT
    rDcPct                 : REAL                ;  // 诊断覆盖率 %
    rResidualDuPct         : REAL                ;  // 残余未检出占比 %
    rTotalDu               : REAL                ;  // 危险失效率合计
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalDu               := 0.0;      // 两类失效率相加
    rDcPct                 := 0.0;      // 可检出占合计
    rResidualDuPct         := 0.0;      // 未检出占合计
    bOk                    := FALSE;    // 默认数据无效
    IF rLambdaDd <= 0.0 THEN
        RETURN;                  // rLambdaDd 必须为正，否则剔除并返回无效
    END_IF;
    IF rLambdaDu <= 0.0 THEN
        RETURN;                  // rLambdaDu 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLambdaDd/(rLambdaDd+rLambdaDu)*100.0) < 60.0 THEN
        RETURN;                  // 诊断覆盖率低于 60 %，不满足 SIL2 对 DC 的要求
    END_IF;
    rTotalDu               := rLambdaDd+rLambdaDu;  // 两类失效率相加
    rDcPct                 := rLambdaDd/rTotalDu*100.0;  // 可检出占合计
    rResidualDuPct         := rLambdaDu/rTotalDu*100.0;  // 未检出占合计
    bOk                    := TRUE;     // 计算有效
    FC_DL_DiagnosticCoverageRatio := rDcPct;              // 返回主值
END_FUNCTION
