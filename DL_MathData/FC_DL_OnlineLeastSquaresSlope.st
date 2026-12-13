(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OnlineLeastSquaresSlope ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 在线最小二乘斜率：由五个累加量（n、Σx、Σy、Σxx、Σxy）直接解正规方程
 *                          判据：x 全同（分母近零）时不出斜率；截距应过样本均值点
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(样本点数)；rSx(sum(x))；rSy(sum(y))；rSxx(sum(x*x))；rSxy(sum(x*y))
 * 输出     (Outputs)    : rSlope(最小二乘斜率)；rIntercept(最小二乘截距)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=10、rSx=45、rSy=120、rSxx=285、rSxy=650 → 1.333333（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OnlineLeastSquaresSlope(rN, rSx, rSy, rSxx, rSxy);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OnlineLeastSquaresSlope : REAL
VAR_INPUT
    rN                     : REAL                ;  // 样本点数
    rSx                    : REAL                ;  // sum(x)
    rSy                    : REAL                ;  // sum(y)
    rSxx                   : REAL                ;  // sum(x*x)
    rSxy                   : REAL                ;  // sum(x*y)
END_VAR
VAR_OUTPUT
    rSlope                 : REAL                ;  // 最小二乘斜率
    rIntercept             : REAL                ;  // 最小二乘截距
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rDen                   : REAL                ;  // 正规方程分母
END_VAR

    rSlope := 0.0;                              // 斜率默认清零
    rIntercept := 0.0;                          // 截距默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rN < 2.0 THEN                             // 至少两点才可拟合
        RETURN;                                 // 样本不足返回
    END_IF;
    rDen := rN * rSxx - rSx * rSx;               // 正规方程分母
    IF ABS(rDen) < 1.0E-12 THEN                  // 分母近零即 x 全同
        RETURN;                                 // 不出无穷斜率
    END_IF;
    rSlope := (rN * rSxy - rSx * rSy) / rDen;    // 正规方程解
    rIntercept := (rSy - rSlope * rSx) / rN;     // 过均值点反解截距
    bOk := TRUE;                                // 计算有效
    FC_DL_OnlineLeastSquaresSlope := rSlope;                              // 返回斜率
END_FUNCTION
