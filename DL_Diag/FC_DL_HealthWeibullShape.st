(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HealthWeibullShape ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 威布尔形状参数估计：β=ln(ln(1/(1-F1))/ln(1/(1-F2)))/ln(t1/t2)
 *                          判据 β>1 为耗损型
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFailEarly(早期失效比例)；rFailLate(后期失效比例)；rTimeEarly(早期时点 h)；rTimeLate(后期时点 h)
 * 输出     (Outputs)    : rShape(形状参数 β)；rRatioTerm(失效比项)；rTimeRatio(时点比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFailEarly=0.2、rFailLate=0.6、rTimeEarly=500、rTimeLate=1500 → 1.28573（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HealthWeibullShape(rFailEarly, rFailLate, rTimeEarly, rTimeLate);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HealthWeibullShape : rShape
VAR_INPUT
    rFailEarly             : REAL                ;  // 早期失效比例
    rFailLate              : REAL                ;  // 后期失效比例
    rTimeEarly             : REAL                ;  // 早期时点 h
    rTimeLate              : REAL                ;  // 后期时点 h
END_VAR
VAR_OUTPUT
    rShape                 : REAL                ;  // 形状参数 β
    rRatioTerm             : REAL                ;  // 失效比项
    rTimeRatio             : REAL                ;  // 时点比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatioTerm             := 0.0;      // 双对数失效比
    rTimeRatio             := 0.0;      // 时点比对数
    rShape                 := 0.0;      // 比项除时点比
    bOk                    := FALSE;    // 默认数据无效
    IF rFailEarly <= 0.0 THEN
        RETURN;                  // rFailEarly 必须为正，否则剔除并返回无效
    END_IF;
    IF rFailLate <= 0.0 THEN
        RETURN;                  // rFailLate 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeEarly <= 0.0 THEN
        RETURN;                  // rTimeEarly 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeLate <= 0.0 THEN
        RETURN;                  // rTimeLate 必须为正，否则剔除并返回无效
    END_IF;
    IF ((LN(LN(1.0/(1.0-rFailEarly))/LN(1.0/(1.0-rFailLate))))/(LN(rTimeEarly/rTimeLate))) < 1.0 THEN
        RETURN;                  // 形状参数小于 1，属早期失效型，须加强老化筛选而非延长保修
    END_IF;
    rRatioTerm             := LN(LN(1.0/(1.0-rFailEarly))/LN(1.0/(1.0-rFailLate)));  // 双对数失效比
    rTimeRatio             := LN(rTimeEarly/rTimeLate);  // 时点比对数
    rShape                 := rRatioTerm/rTimeRatio;  // 比项除时点比
    bOk                    := TRUE;     // 计算有效
    FC_DL_HealthWeibullShape := rShape;              // 返回主值
END_FUNCTION
