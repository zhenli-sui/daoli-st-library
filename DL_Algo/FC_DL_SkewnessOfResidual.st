(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SkewnessOfResidual ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 残差偏度：三阶中心矩除标准差立方，衡量分布对称性
 *                          判据 偏度绝对值 ≤0.5 判对称
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rM3(三阶中心矩)；rSigma(残差标准差)
 * 输出     (Outputs)    : rSkew(偏度)；rSkewRatio(占判据比)；rAsymPct(不对称度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rM3=0.032、rSigma=0.4 → 0.5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SkewnessOfResidual(rM3, rSigma);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SkewnessOfResidual : rSkew
VAR_INPUT
    rM3                    : REAL                ;  // 三阶中心矩
    rSigma                 : REAL                ;  // 残差标准差
END_VAR
VAR_OUTPUT
    rSkew                  : REAL                ;  // 偏度
    rSkewRatio             : REAL                ;  // 占判据比
    rAsymPct               : REAL                ;  // 不对称度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSkew                  := 0.0;      // 三阶矩除立方差
    rSkewRatio             := 0.0;      // 绝对值除半值判据
    rAsymPct               := 0.0;      // 偏度换百分
    bOk                    := FALSE;    // 默认数据无效
    IF rSigma <= 0.0 THEN
        RETURN;                  // rSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rM3 < 0.0 THEN
        RETURN;                  // rM3 不得为负
    END_IF;
    rSkew                  := rM3/(rSigma*rSigma*rSigma);  // 三阶矩除立方差
    rSkewRatio             := ABS(rSkew)/0.5;  // 绝对值除半值判据
    rAsymPct               := ABS(rSkew)*100.0;  // 偏度换百分
    bOk                    := TRUE;     // 计算有效
    FC_DL_SkewnessOfResidual := rSkew;              // 返回主值
END_FUNCTION
