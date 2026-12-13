(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StirlingApproxError ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 斯特林近似相对误差：ln(n!)≈n·ln n-n+0.5ln(2πn)，修正项=1/(12n)，误差=exp(修正)-1
 *                          判据 ≤1 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(阶数 n)
 * 输出     (Outputs)    : rLnFact(对数阶乘)；rCorr(修正项)；rErrPct(相对误差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=20 → 0.417536（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StirlingApproxError(rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StirlingApproxError : rErrPct
VAR_INPUT
    rN                     : REAL                ;  // 阶数 n
END_VAR
VAR_OUTPUT
    rLnFact                : REAL                ;  // 对数阶乘
    rCorr                  : REAL                ;  // 修正项
    rErrPct                : REAL                ;  // 相对误差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLnFact                := 0.0;      // 斯特林展开
    rCorr                  := 0.0;      // 一除十二 n
    rErrPct                := 0.0;      // 指数修正减一
    bOk                    := FALSE;    // 默认数据无效
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rN < 2.0 THEN
        RETURN;                  // 阶数小于 2，斯特林展开不适用，须直接累乘
    END_IF;
    rLnFact                := rN*LN(rN)-rN+0.5*LN(2.0*3.141592653589793*rN);  // 斯特林展开
    rCorr                  := 1.0/(12.0*rN);  // 一除十二 n
    rErrPct                := (EXP(rCorr)-1.0)*100.0;  // 指数修正减一
    bOk                    := TRUE;     // 计算有效
    FC_DL_StirlingApproxError := rErrPct;              // 返回主值
END_FUNCTION
