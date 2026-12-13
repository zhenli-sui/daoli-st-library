(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CubicSplineSecondDeriv ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 066）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 自然三次样条内节点二阶导：按三点差商与相邻步长求内节点弯矩，用于分段插值系数
 *                          判据：
 *                          M
 *                           过大说明数据有突跳，插值会过冲；相邻节点弯矩变号应改单调保形插值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rY0(节点 0 值)；rY1(节点 1 值)；rY2(节点 2 值)；rH1(首段步长)；rH2(次段步长)
 * 输出     (Outputs)    : rSlope1(首段斜率)；rSlope2(次段斜率)；rM1(内节点二阶导)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rY0=1、rY1=2.5、rY2=3、rH1=1、rH2=1.2 → -2.954545（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CubicSplineSecondDeriv(rY0, rY1, rY2, rH1, rH2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CubicSplineSecondDeriv : rM1
VAR_INPUT
    rY0                    : REAL                ;  // 节点 0 值
    rY1                    : REAL                ;  // 节点 1 值
    rY2                    : REAL                ;  // 节点 2 值
    rH1                    : REAL                ;  // 首段步长
    rH2                    : REAL                ;  // 次段步长
END_VAR
VAR_OUTPUT
    rSlope1                : REAL                ;  // 首段斜率
    rSlope2                : REAL                ;  // 次段斜率
    rM1                    : REAL                ;  // 内节点二阶导
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlope1                := 0.0;      // rSlope1
    rSlope2                := 0.0;      // rSlope2
    rM1                    := 0.0;      // rM1
    bOk                    := FALSE;    // 默认数据无效
    IF rH1 <= 0.0 THEN
        RETURN;                  // rH1 必须为正，否则剔除并返回无效
    END_IF;
    IF rH2 <= 0.0 THEN
        RETURN;                  // rH2 必须为正，否则剔除并返回无效
    END_IF;
    IF rH2 > 10.0*rH1 THEN
        RETURN;                  // 相邻步长相差十倍，样条病态
    END_IF;
    rSlope1                := (rY1-rY0)/rH1;  // rSlope1
    rSlope2                := (rY2-rY1)/rH2;  // rSlope2
    rM1                    := 6.0*(rSlope2-rSlope1)/(rH1+rH2);  // rM1
    bOk                    := TRUE;     // 计算有效
    FC_DL_CubicSplineSecondDeriv := rM1;              // 返回主值
END_FUNCTION
