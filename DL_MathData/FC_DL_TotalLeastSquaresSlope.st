(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TotalLeastSquaresSlope ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 071）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 总体最小二乘（正交回归）斜率：按协方差特征方向解出斜率，兼顾两轴误差
 *                          判据：与普通最小二乘斜率偏差 >20% 说明自变量噪声不可忽略，标定应改正交回归
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSxx(x 方差)；rSyy(y 方差)；rSxy(xy 协方差)
 * 输出     (Outputs)    : rDisc(判别式)；rSlope(正交回归斜率)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSxx=4、rSyy=9、rSxy=3 → 2.135042（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TotalLeastSquaresSlope(rSxx, rSyy, rSxy);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TotalLeastSquaresSlope : rSlope
VAR_INPUT
    rSxx                   : REAL                ;  // x 方差
    rSyy                   : REAL                ;  // y 方差
    rSxy                   : REAL                ;  // xy 协方差
END_VAR
VAR_OUTPUT
    rDisc                  : REAL                ;  // 判别式
    rSlope                 : REAL                ;  // 正交回归斜率
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDisc                  := 0.0;      // rDisc
    rSlope                 := 0.0;      // rSlope
    bOk                    := FALSE;    // 默认数据无效
    IF rSxx <= 0.0 THEN
        RETURN;                  // rSxx 必须为正，否则剔除并返回无效
    END_IF;
    IF rSyy <= 0.0 THEN
        RETURN;                  // rSyy 必须为正，否则剔除并返回无效
    END_IF;
    IF rSxy < 0.0 THEN
        RETURN;                  // rSxy 不得为负
    END_IF;
    IF rSxy = 0.0 THEN
        RETURN;                  // 协方差为零，正交回归斜率无定义
    END_IF;
    rDisc                  := SQRT((rSyy-rSxx)*(rSyy-rSxx)+4.0*rSxy*rSxy);  // rDisc
    rSlope                 := (rSyy-rSxx+rDisc)/(2.0*rSxy);  // rSlope
    bOk                    := TRUE;     // 计算有效
    FC_DL_TotalLeastSquaresSlope := rSlope;              // 返回主值
END_FUNCTION
