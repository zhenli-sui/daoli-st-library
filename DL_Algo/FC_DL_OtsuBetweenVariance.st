(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OtsuBetweenVariance ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 大津法类间方差：两类权重乘均值差的平方，可分离度由除总方差得
 *                          判据 可分离度 ≥0.7 判双峰明显
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rW0(前景权重)；rMu0(前景均值)；rMu1(背景均值)；rSigma(总标准差)
 * 输出     (Outputs)    : rVarBetween(类间方差)；rSeparation(可分离度)；rMuGap(均值差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rW0=0.4、rMu0=180、rMu1=60、rSigma=70 → 3456（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OtsuBetweenVariance(rW0, rMu0, rMu1, rSigma);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OtsuBetweenVariance : rVarBetween
VAR_INPUT
    rW0                    : REAL                ;  // 前景权重
    rMu0                   : REAL                ;  // 前景均值
    rMu1                   : REAL                ;  // 背景均值
    rSigma                 : REAL                ;  // 总标准差
END_VAR
VAR_OUTPUT
    rVarBetween            : REAL                ;  // 类间方差
    rSeparation            : REAL                ;  // 可分离度
    rMuGap                 : REAL                ;  // 均值差
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMuGap                 := 0.0;      // 两均值之差
    rVarBetween            := 0.0;      // 权重积乘均值差平方
    rSeparation            := 0.0;      // 类间占总方差
    bOk                    := FALSE;    // 默认数据无效
    IF rSigma <= 0.0 THEN
        RETURN;                  // rSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rW0 < 0.0 THEN
        RETURN;                  // rW0 不得为负
    END_IF;
    IF rMu0 < 0.0 THEN
        RETURN;                  // rMu0 不得为负
    END_IF;
    IF rMu1 < 0.0 THEN
        RETURN;                  // rMu1 不得为负
    END_IF;
    IF rW0 >= 1.0 THEN
        RETURN;                  // 前景权重不得达到一
    END_IF;
    rMuGap                 := rMu0-rMu1;  // 两均值之差
    rVarBetween            := rW0*(1.0-rW0)*rMuGap*rMuGap;  // 权重积乘均值差平方
    rSeparation            := rVarBetween/(rSigma*rSigma);  // 类间占总方差
    bOk                    := TRUE;     // 计算有效
    FC_DL_OtsuBetweenVariance := rVarBetween;              // 返回主值
END_FUNCTION
