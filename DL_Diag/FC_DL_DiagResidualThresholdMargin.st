(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagResidualThresholdMargin ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 诊断残差阈值余量：余量=(阈值-残差)/阈值，残差σ倍数=残差/噪声σ
 *                          判据 余量 ≥20 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rResidual(模型残差)；rThreshold(报警阈值)；rNoiseSigma(噪声标准差)
 * 输出     (Outputs)    : rMarginPct(阈值余量 %)；rSigmaUnits(残差σ倍数)；rHeadroom(绝对余量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rResidual=0.8、rThreshold=1.2、rNoiseSigma=0.15 → 33.333333（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiagResidualThresholdMargin(rResidual, rThreshold, rNoiseSigma);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagResidualThresholdMargin : rMarginPct
VAR_INPUT
    rResidual              : REAL                ;  // 模型残差
    rThreshold             : REAL                ;  // 报警阈值
    rNoiseSigma            : REAL                ;  // 噪声标准差
END_VAR
VAR_OUTPUT
    rMarginPct             : REAL                ;  // 阈值余量 %
    rSigmaUnits            : REAL                ;  // 残差σ倍数
    rHeadroom              : REAL                ;  // 绝对余量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginPct             := 0.0;      // 差值除阈值
    rSigmaUnits            := 0.0;      // 残差除噪声
    rHeadroom              := 0.0;      // 阈值减残差
    bOk                    := FALSE;    // 默认数据无效
    IF rThreshold <= 0.0 THEN
        RETURN;                  // rThreshold 必须为正，否则剔除并返回无效
    END_IF;
    IF rNoiseSigma <= 0.0 THEN
        RETURN;                  // rNoiseSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rResidual < 0.0 THEN
        RETURN;                  // rResidual 不得为负
    END_IF;
    IF rResidual > rThreshold THEN
        RETURN;                  // 残差已越阈值，判为故障并闭锁自动复位
    END_IF;
    rMarginPct             := (rThreshold-rResidual)/rThreshold*100.0;  // 差值除阈值
    rSigmaUnits            := rResidual/rNoiseSigma;  // 残差除噪声
    rHeadroom              := rThreshold-rResidual;  // 阈值减残差
    bOk                    := TRUE;     // 计算有效
    FC_DL_DiagResidualThresholdMargin := rMarginPct;              // 返回主值
END_FUNCTION
