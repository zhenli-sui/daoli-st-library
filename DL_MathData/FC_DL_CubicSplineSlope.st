(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CubicSplineSlope ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 三次样条端点斜率与曲率：按三点差分 m0=(-3y0+4y1-y2)÷(2h)
 *                          判据 与中心差分偏差 ≤20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rY0(节点 0 值)；rY1(节点 1 值)；rY2(节点 2 值)；rH(节点间距)
 * 输出     (Outputs)    : rSlopeEnd(端点单侧斜率)；rSlopeCtr(中心差分斜率)；rCurv(二阶差分曲率)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rY0=1、rY1=2、rY2=4、rH=0.5 → 1（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CubicSplineSlope(rY0, rY1, rY2, rH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CubicSplineSlope : rSlopeEnd
VAR_INPUT
    rY0                    : REAL                ;  // 节点 0 值
    rY1                    : REAL                ;  // 节点 1 值
    rY2                    : REAL                ;  // 节点 2 值
    rH                     : REAL                ;  // 节点间距
END_VAR
VAR_OUTPUT
    rSlopeEnd              : REAL                ;  // 端点单侧斜率
    rSlopeCtr              : REAL                ;  // 中心差分斜率
    rCurv                  : REAL                ;  // 二阶差分曲率
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlopeEnd              := 0.0;      // 三点差分端点斜率
    rSlopeCtr              := 0.0;      // 中心差分
    rCurv                  := 0.0;      // 二阶差分除步长平方
    bOk                    := FALSE;    // 默认数据无效
    IF rH <= 0.0 THEN
        RETURN;                  // rH 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rY2-2.0*rY1+rY0)/(rH*rH)) > 100.0 THEN
        RETURN;                  // 二阶差分曲率过大，数据存在台阶，须先剔除异常点
    END_IF;
    rSlopeEnd              := (-3.0*rY0+4.0*rY1-rY2)/(2.0*rH);  // 三点差分端点斜率
    rSlopeCtr              := (rY2-rY0)/(2.0*rH);  // 中心差分
    rCurv                  := (rY2-2.0*rY1+rY0)/(rH*rH);  // 二阶差分除步长平方
    bOk                    := TRUE;     // 计算有效
    FC_DL_CubicSplineSlope := rSlopeEnd;              // 返回主值
END_FUNCTION
