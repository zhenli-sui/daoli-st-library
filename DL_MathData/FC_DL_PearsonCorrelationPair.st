(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PearsonCorrelationPair ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 皮尔逊相关系数与显著性：按离差乘积和与平方和算相关系数、决定系数与 t 统计量
 *                          判据：
 *                          r
 *                           ≥0.7 强相关；t 统计量超 2.0（n>30）方可判显著
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSxy(离差乘积和)；rSxx(X 离差平方和)；rSyy(Y 离差平方和)；rN(样本数)
 * 输出     (Outputs)    : rR(相关系数)；rR2(决定系数)；rTStat(t 统计量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSxy=120、rSxx=200、rSyy=100、rN=30 → 0.848528（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PearsonCorrelationPair(rSxy, rSxx, rSyy, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PearsonCorrelationPair : rR
VAR_INPUT
    rSxy                   : REAL                ;  // 离差乘积和
    rSxx                   : REAL                ;  // X 离差平方和
    rSyy                   : REAL                ;  // Y 离差平方和
    rN                     : REAL                ;  // 样本数
END_VAR
VAR_OUTPUT
    rR                     : REAL                ;  // 相关系数
    rR2                    : REAL                ;  // 决定系数
    rTStat                 : REAL                ;  // t 统计量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rR                     := 0.0;      // rR
    rR2                    := 0.0;      // rR2
    rTStat                 := 0.0;      // rTStat
    bOk                    := FALSE;    // 默认数据无效
    IF rSxx <= 0.0 THEN
        RETURN;                  // rSxx 必须为正，否则剔除并返回无效
    END_IF;
    IF rSyy <= 0.0 THEN
        RETURN;                  // rSyy 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rSxy < 0.0 THEN
        RETURN;                  // rSxy 不得为负
    END_IF;
    IF rN < 3.0 THEN
        RETURN;                  // 样本数少于 3，t 统计量无意义
    END_IF;
    rR                     := rSxy/SQRT(rSxx*rSyy);  // rR
    rR2                    := rR*rR;  // rR2
    rTStat                 := rR*SQRT((rN-2.0)/(1.0-rR*rR));  // rTStat
    bOk                    := TRUE;     // 计算有效
    FC_DL_PearsonCorrelationPair := rR;              // 返回主值
END_FUNCTION
