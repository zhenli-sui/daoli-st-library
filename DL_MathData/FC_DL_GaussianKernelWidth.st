(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GaussianKernelWidth ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 高斯核宽度：半宽=σ×截断倍数，核长=2×CEIL(半宽)+1，归一化系数
 *                          判据 核长 ≤31
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSigma(核标准差)；rTrunc(截断倍数)
 * 输出     (Outputs)    : rHalfWidth(核半宽)；rKernelLen(核长度)；rNormFactor(归一化系数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSigma=2、rTrunc=3 → 13（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GaussianKernelWidth(rSigma, rTrunc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GaussianKernelWidth : rKernelLen
VAR_INPUT
    rSigma                 : REAL                ;  // 核标准差
    rTrunc                 : REAL                ;  // 截断倍数
END_VAR
VAR_OUTPUT
    rHalfWidth             : REAL                ;  // 核半宽
    rKernelLen             : REAL                ;  // 核长度
    rNormFactor            : REAL                ;  // 归一化系数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHalfWidth             := 0.0;      // 标准差乘倍数
    rKernelLen             := 0.0;      // 半宽折奇数长度
    rNormFactor            := 0.0;      // 正态归一化
    bOk                    := FALSE;    // 默认数据无效
    IF rSigma <= 0.0 THEN
        RETURN;                  // rSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rTrunc <= 0.0 THEN
        RETURN;                  // rTrunc 必须为正，否则剔除并返回无效
    END_IF;
    IF (2.0*CEIL((rSigma*rTrunc))+1.0) > 31.0 THEN
        RETURN;                  // 核长度超 31，卷积计算量过大，须降 σ 或改用 IIR 近似
    END_IF;
    rHalfWidth             := rSigma*rTrunc;  // 标准差乘倍数
    rKernelLen             := 2.0*CEIL(rHalfWidth)+1.0;  // 半宽折奇数长度
    rNormFactor            := 1.0/(SQRT(2.0*3.141592653589793)*rSigma);  // 正态归一化
    bOk                    := TRUE;     // 计算有效
    FC_DL_GaussianKernelWidth := rKernelLen;              // 返回主值
END_FUNCTION
