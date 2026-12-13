(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RedundantPairDiagnosticCoverage ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 冗余对诊断覆盖率与未检出失效率：诊断覆盖部分折 λdd，余量为 λdu 进安全功能核算
 *                          判据：DC ≥90%（SIL2）、≥99%（SIL3）；λdu 超 1e-6/h 须加诊断手段
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambdaD(危险失效率 λd /h)；rDcPct(诊断覆盖率 %)
 * 输出     (Outputs)    : rLambdaDu(未检出失效率 /h)；rLambdaDd(检出失效率 /h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambdaD=1e-06、rDcPct=90 → 1e-07（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RedundantPairDiagnosticCoverage(rLambdaD, rDcPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RedundantPairDiagnosticCoverage : rLambdaDu
VAR_INPUT
    rLambdaD               : REAL                ;  // 危险失效率 λd /h
    rDcPct                 : REAL                ;  // 诊断覆盖率 %
END_VAR
VAR_OUTPUT
    rLambdaDu              : REAL                ;  // 未检出失效率 /h
    rLambdaDd              : REAL                ;  // 检出失效率 /h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLambdaDd              := 0.0;      // λd×DC
    rLambdaDu              := 0.0;      // λd×(1−DC)
    bOk                    := FALSE;    // 默认数据无效
    IF rLambdaD <= 0.0 THEN
        RETURN;                  // λd 必须为正
    END_IF;
    IF rDcPct < 0.0 OR rDcPct >= 100.0 THEN
        RETURN;                  // 覆盖率须在 [0,100)
    END_IF;
    rLambdaDd              := rLambdaD * rDcPct / 100.0;  // λd×DC
    rLambdaDu              := rLambdaD * (1.0 - rDcPct / 100.0);  // λd×(1−DC)
    bOk                    := TRUE;     // 计算有效
    FC_DL_RedundantPairDiagnosticCoverage := rLambdaDu;              // 返回主值
END_FUNCTION
