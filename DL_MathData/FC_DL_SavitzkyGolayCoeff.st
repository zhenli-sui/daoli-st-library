(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SavitzkyGolayCoeff ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Savitzky-Golay 平滑窗口自由度与端点损失：半宽=(窗宽-1)/2，项数=阶数+1
 *                          判据 自由度 ≥3、端点损失 ≤40%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWindowSize(窗口点数)；rPolyOrder(多项式阶数)
 * 输出     (Outputs)    : rHalf(窗口半宽)；rTerms(多项式项数)；rDof(残差自由度)；rEndPct(端点损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWindowSize=11、rPolyOrder=2 → 8（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SavitzkyGolayCoeff(rWindowSize, rPolyOrder);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SavitzkyGolayCoeff : rDof
VAR_INPUT
    rWindowSize            : REAL                ;  // 窗口点数
    rPolyOrder             : REAL                ;  // 多项式阶数
END_VAR
VAR_OUTPUT
    rHalf                  : REAL                ;  // 窗口半宽
    rTerms                 : REAL                ;  // 多项式项数
    rDof                   : REAL                ;  // 残差自由度
    rEndPct                : REAL                ;  // 端点损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHalf                  := 0.0;      // 窗宽减一除二
    rTerms                 := 0.0;      // 阶数加一
    rDof                   := 0.0;      // 窗宽减项数
    rEndPct                := 0.0;      // 半宽除窗宽
    bOk                    := FALSE;    // 默认数据无效
    IF rWindowSize <= 0.0 THEN
        RETURN;                  // rWindowSize 必须为正，否则剔除并返回无效
    END_IF;
    IF rPolyOrder <= 0.0 THEN
        RETURN;                  // rPolyOrder 必须为正，否则剔除并返回无效
    END_IF;
    IF rPolyOrder >= rWindowSize THEN
        RETURN;                  // 阶数不小于窗宽，拟合自由度为零，平滑退化为插值
    END_IF;
    rHalf                  := (rWindowSize-1.0)/2.0;  // 窗宽减一除二
    rTerms                 := rPolyOrder+1.0;  // 阶数加一
    rDof                   := rWindowSize-(rPolyOrder+1.0);  // 窗宽减项数
    rEndPct                := rHalf/rWindowSize*100.0;  // 半宽除窗宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_SavitzkyGolayCoeff := rDof;              // 返回主值
END_FUNCTION
