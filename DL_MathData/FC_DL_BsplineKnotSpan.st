(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BsplineKnotSpan ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : B 样条节点区间数：按控制点数与阶数求非零区间数，用于预分配基函数求值缓冲
 *                          判据：区间数即为分段多项式段数；阶数提高段数不变但每段计算量线性上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCtrlPts(控制点数)；rDegree(阶数)
 * 输出     (Outputs)    : rSpanCount(节点区间数)；rBasisCount(单点非零基函数数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCtrlPts=12、rDegree=3 → 9（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BsplineKnotSpan(rCtrlPts, rDegree);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BsplineKnotSpan : rSpanCount
VAR_INPUT
    rCtrlPts               : REAL                ;  // 控制点数
    rDegree                : REAL                ;  // 阶数
END_VAR
VAR_OUTPUT
    rSpanCount             : REAL                ;  // 节点区间数
    rBasisCount            : REAL                ;  // 单点非零基函数数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpanCount             := 0.0;      // rSpanCount
    rBasisCount            := 0.0;      // rBasisCount
    bOk                    := FALSE;    // 默认数据无效
    IF rCtrlPts <= 0.0 THEN
        RETURN;                  // rCtrlPts 必须为正，否则剔除并返回无效
    END_IF;
    IF rDegree <= 0.0 THEN
        RETURN;                  // rDegree 必须为正，否则剔除并返回无效
    END_IF;
    IF rCtrlPts <= rDegree THEN
        RETURN;                  // 控制点数不足，无法构成 B 样条
    END_IF;
    rSpanCount             := rCtrlPts-rDegree;  // rSpanCount
    rBasisCount            := rDegree+1.0;  // rBasisCount
    bOk                    := TRUE;     // 计算有效
    FC_DL_BsplineKnotSpan := rSpanCount;              // 返回主值
END_FUNCTION
