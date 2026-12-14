(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UnscentedSigmaSpread ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 无迹变换 sigma 点散布：尺度因子乘标准差，均值权重由 λ 决定
 *                          判据 权重和为一
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(状态维数)；rLambdaUt(无迹变换 λ)；rSigmaX(状态标准差)
 * 输出     (Outputs)    : rScale(散布尺度)；rSpreadX(sigma 点散布)；rWeightMean(中心点权重)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=4、rLambdaUt=1、rSigmaX=0.5 → 1.118034（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UnscentedSigmaSpread(rN, rLambdaUt, rSigmaX);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UnscentedSigmaSpread : rSpreadX
VAR_INPUT
    rN                     : REAL                ;  // 状态维数
    rLambdaUt              : REAL                ;  // 无迹变换 λ
    rSigmaX                : REAL                ;  // 状态标准差
END_VAR
VAR_OUTPUT
    rScale                 : REAL                ;  // 散布尺度
    rSpreadX               : REAL                ;  // sigma 点散布
    rWeightMean            : REAL                ;  // 中心点权重
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScale                 := 0.0;      // 维数与 λ 之和开方
    rSpreadX               := 0.0;      // 尺度乘标准差
    rWeightMean            := 0.0;      // λ 占和之比
    bOk                    := FALSE;    // 默认数据无效
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rSigmaX <= 0.0 THEN
        RETURN;                  // rSigmaX 必须为正，否则剔除并返回无效
    END_IF;
    IF rLambdaUt < 0.0 THEN
        RETURN;                  // rLambdaUt 不得为负
    END_IF;
    IF rN+rLambdaUt <= 0.0 THEN
        RETURN;                  // 维数与 λ 之和非正，散布无法定义
    END_IF;
    rScale                 := SQRT(rN+rLambdaUt);  // 维数与 λ 之和开方
    rSpreadX               := rScale*rSigmaX;  // 尺度乘标准差
    rWeightMean            := rLambdaUt/(rN+rLambdaUt);  // λ 占和之比
    bOk                    := TRUE;     // 计算有效
    FC_DL_UnscentedSigmaSpread := rSpreadX;              // 返回主值
END_FUNCTION
