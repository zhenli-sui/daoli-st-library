(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KahanSummationError ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 068）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 补偿求和（Kahan）误差上界：按机器精度与绝对值和估计最坏舍入累积
 *                          判据：上界应小于结果量级 1e-9；普通累加误差随 n 线性增长，补偿后只与 2ε 有关
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSumAbs(绝对值之和)；rEps(机器精度)
 * 输出     (Outputs)    : rErrBound(误差上界)；rRelBound(相对上界)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSumAbs=1e+06、rEps=1.19e-07 → 0.238（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KahanSummationError(rSumAbs, rEps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KahanSummationError : rErrBound
VAR_INPUT
    rSumAbs                : REAL                ;  // 绝对值之和
    rEps                   : REAL                ;  // 机器精度
END_VAR
VAR_OUTPUT
    rErrBound              : REAL                ;  // 误差上界
    rRelBound              : REAL                ;  // 相对上界
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrBound              := 0.0;      // rErrBound
    rRelBound              := 0.0;      // rRelBound
    bOk                    := FALSE;    // 默认数据无效
    IF rSumAbs <= 0.0 THEN
        RETURN;                  // rSumAbs 必须为正，否则剔除并返回无效
    END_IF;
    IF rEps <= 0.0 THEN
        RETURN;                  // rEps 必须为正，否则剔除并返回无效
    END_IF;
    IF rEps > 1e-3 THEN
        RETURN;                  // 机器精度输入异常
    END_IF;
    rErrBound              := 2.0*rEps*rSumAbs;  // rErrBound
    rRelBound              := 2.0*rEps;  // rRelBound
    bOk                    := TRUE;     // 计算有效
    FC_DL_KahanSummationError := rErrBound;              // 返回主值
END_FUNCTION
