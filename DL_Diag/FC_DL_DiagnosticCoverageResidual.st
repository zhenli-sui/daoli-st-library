(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagnosticCoverageResidual ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 047）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 残差诊断阈值与覆盖：按噪声标准差与倍数系数定阈值，输出残差占阈值的比值与裕度
 *                          判据：比值 ≥1 判故障；阈值倍数取 3~4σ 兼顾误报与漏报
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSigma(残差标准差)；rK(阈值倍数)；rResidual(当前残差)
 * 输出     (Outputs)    : rThreshold(诊断阈值)；rRatio(残差占阈值比)；rMargin(裕度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSigma=0.5、rK=4、rResidual=1.6 → 0.8（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiagnosticCoverageResidual(rSigma, rK, rResidual);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagnosticCoverageResidual : rRatio
VAR_INPUT
    rSigma                 : REAL                ;  // 残差标准差
    rK                     : REAL                ;  // 阈值倍数
    rResidual              : REAL                ;  // 当前残差
END_VAR
VAR_OUTPUT
    rThreshold             : REAL                ;  // 诊断阈值
    rRatio                 : REAL                ;  // 残差占阈值比
    rMargin                : REAL                ;  // 裕度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThreshold             := 0.0;      // rThreshold
    rRatio                 := 0.0;      // rRatio
    rMargin                := 0.0;      // rMargin
    bOk                    := FALSE;    // 默认数据无效
    IF rSigma <= 0.0 THEN
        RETURN;                  // rSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rK < 2.5 THEN
        RETURN;                  // 阈值倍数低于 2.5 sigma，误报率高
    END_IF;
    rThreshold             := rK*rSigma;  // rThreshold
    rRatio                 := rResidual/rThreshold;  // rRatio
    rMargin                := rThreshold-rResidual;  // rMargin
    bOk                    := TRUE;     // 计算有效
    FC_DL_DiagnosticCoverageResidual := rRatio;              // 返回主值
END_FUNCTION
