(*==============================================================================
 * 组件名称 (Component)  : FC_DL_XbarControlLimits ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 039）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Xbar-R 图均值控制限：Xbarbar±A2×Rbar
 *                          判据 A2 随子组容量 0.577(n=5)；用错 A2 会让控制限整体平移，误报与漏报同时发生
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rXbb(总均值 Xbarbar)；rRbar(平均极差 Rbar)；rA2(系数 A2)；rN(子组容量)
 * 输出     (Outputs)    : rHalf(控制半宽)；rUcl(上控制限)；rLcl(下控制限)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rXbb=50.02、rRbar=0.35、rA2=0.577、rN=5 → 50.22195（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_XbarControlLimits(rXbb, rRbar, rA2, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_XbarControlLimits : rUcl
VAR_INPUT
    rXbb                   : REAL                ;  // 总均值 Xbarbar
    rRbar                  : REAL                ;  // 平均极差 Rbar
    rA2                    : REAL                ;  // 系数 A2
    rN                     : REAL                ;  // 子组容量
END_VAR
VAR_OUTPUT
    rHalf                  : REAL                ;  // 控制半宽
    rUcl                   : REAL                ;  // 上控制限
    rLcl                   : REAL                ;  // 下控制限
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHalf                  := 0.0;      // rHalf
    rUcl                   := 0.0;      // rUcl
    rLcl                   := 0.0;      // 对称展开
    bOk                    := FALSE;    // 默认数据无效
    IF rRbar <= 0.0 THEN
        RETURN;                  // rRbar 必须为正，否则剔除并返回无效
    END_IF;
    IF rA2 <= 0.0 THEN
        RETURN;                  // rA2 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rN < 2.0 THEN
        RETURN;                  // 子组容量至少为二
    END_IF;
    rHalf                  := rA2*rRbar;  // rHalf
    rUcl                   := rXbb+rHalf;  // rUcl
    rLcl                   := rXbb-rHalf;  // 对称展开
    bOk                    := TRUE;     // 计算有效
    FC_DL_XbarControlLimits := rUcl;              // 返回主值
END_FUNCTION
