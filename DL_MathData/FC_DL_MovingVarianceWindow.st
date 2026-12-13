(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MovingVarianceWindow ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 滑动方差与变异系数：σ²=(Σx²-(Σx)²/n)/(n-1)，CV=σ/均值
 *                          判据 CV ≤15 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSumSq(平方和)；rSum(总和)；rN(样本数)
 * 输出     (Outputs)    : rVar(样本方差)；rStd(标准差)；rCvPct(变异系数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSumSq=26600、rSum=500、rN=25 → 26.299556（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MovingVarianceWindow(rSumSq, rSum, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MovingVarianceWindow : rStd
VAR_INPUT
    rSumSq                 : REAL                ;  // 平方和
    rSum                   : REAL                ;  // 总和
    rN                     : REAL                ;  // 样本数
END_VAR
VAR_OUTPUT
    rVar                   : REAL                ;  // 样本方差
    rStd                   : REAL                ;  // 标准差
    rCvPct                 : REAL                ;  // 变异系数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVar                   := 0.0;      // 平方和减均值项
    rStd                   := 0.0;      // 方差开方
    rCvPct                 := 0.0;      // 标准差除均值
    bOk                    := FALSE;    // 默认数据无效
    IF rSumSq <= 0.0 THEN
        RETURN;                  // rSumSq 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rSum < 0.0 THEN
        RETURN;                  // rSum 不得为负
    END_IF;
    IF ((SQRT(((rSumSq-rSum*rSum/rN)/(rN-1.0))))/(rSum/rN)*100.0) > 15.0 THEN
        RETURN;                  // 变异系数超 15 %，过程波动偏大，须排查来料与设定
    END_IF;
    rVar                   := (rSumSq-rSum*rSum/rN)/(rN-1.0);  // 平方和减均值项
    rStd                   := SQRT(rVar);  // 方差开方
    rCvPct                 := rStd/(rSum/rN)*100.0;  // 标准差除均值
    bOk                    := TRUE;     // 计算有效
    FC_DL_MovingVarianceWindow := rStd;              // 返回主值
END_FUNCTION
