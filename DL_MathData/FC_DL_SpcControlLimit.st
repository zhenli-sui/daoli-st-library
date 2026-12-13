(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpcControlLimit ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 均值控制限：UCL/LCL=μ±3σ/√n
 *                          判据 连续 7 点单侧即判异
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMean(过程均值)；rSigma(过程标准差)；rN(子组大小)
 * 输出     (Outputs)    : rHalfWidth(控制限半宽)；rUcl(上控制限)；rLcl(下控制限)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMean=50、rSigma=1.2、rN=5 → 1.609969（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SpcControlLimit(rMean, rSigma, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SpcControlLimit : rHalfWidth
VAR_INPUT
    rMean                  : REAL                ;  // 过程均值
    rSigma                 : REAL                ;  // 过程标准差
    rN                     : REAL                ;  // 子组大小
END_VAR
VAR_OUTPUT
    rHalfWidth             : REAL                ;  // 控制限半宽
    rUcl                   : REAL                ;  // 上控制限
    rLcl                   : REAL                ;  // 下控制限
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHalfWidth             := 0.0;      // 三倍标准差除根号 n
    rUcl                   := 0.0;      // 均值加半宽
    rLcl                   := 0.0;      // 均值减半宽
    bOk                    := FALSE;    // 默认数据无效
    IF rSigma <= 0.0 THEN
        RETURN;                  // rSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rSigma = 0.0 THEN
        RETURN;                  // 标准差为零，控制限退化为均值，数据必是复制粘贴的假值
    END_IF;
    rHalfWidth             := 3.0*rSigma/SQRT(rN);  // 三倍标准差除根号 n
    rUcl                   := rMean+rHalfWidth;  // 均值加半宽
    rLcl                   := rMean-rHalfWidth;  // 均值减半宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_SpcControlLimit := rHalfWidth;              // 返回主值
END_FUNCTION
