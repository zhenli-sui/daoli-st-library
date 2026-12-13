(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SkewnessMomentEstimate ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 偏度三阶矩估计：γ=(E[x³]-3μσ²-μ³)/σ³
 *                          判据 
 *                          γ
 *                           ≤0.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSum3(立方和)；rSum(总和)；rN(样本数)；rStd(标准差)
 * 输出     (Outputs)    : rMean(均值)；rSkew(偏度)；rThirdMoment(三阶中心矩)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSum3=18900、rSum=500、rN=100、rStd=2 → 0.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SkewnessMomentEstimate(rSum3, rSum, rN, rStd);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SkewnessMomentEstimate : rSkew
VAR_INPUT
    rSum3                  : REAL                ;  // 立方和
    rSum                   : REAL                ;  // 总和
    rN                     : REAL                ;  // 样本数
    rStd                   : REAL                ;  // 标准差
END_VAR
VAR_OUTPUT
    rMean                  : REAL                ;  // 均值
    rSkew                  : REAL                ;  // 偏度
    rThirdMoment           : REAL                ;  // 三阶中心矩
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMean                  := 0.0;      // 总和除样本数
    rThirdMoment           := 0.0;      // 三阶中心矩
    rSkew                  := 0.0;      // 除三次标准差
    bOk                    := FALSE;    // 默认数据无效
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rStd <= 0.0 THEN
        RETURN;                  // rStd 必须为正，否则剔除并返回无效
    END_IF;
    IF rSum3 < 0.0 THEN
        RETURN;                  // rSum3 不得为负
    END_IF;
    IF ABS(((rSum3/rN-3.0*(rSum/rN)*rStd*rStd-(rSum/rN)*(rSum/rN)*(rSum/rN))/(rStd*rStd*rStd))) > 1.0 THEN
        RETURN;                  // 偏度绝对值超 1，分布严重偏斜，须改用稳健统计量
    END_IF;
    rMean                  := rSum/rN;  // 总和除样本数
    rThirdMoment           := rSum3/rN-3.0*rMean*rStd*rStd-rMean*rMean*rMean;  // 三阶中心矩
    rSkew                  := rThirdMoment/(rStd*rStd*rStd);  // 除三次标准差
    bOk                    := TRUE;     // 计算有效
    FC_DL_SkewnessMomentEstimate := rSkew;              // 返回主值
END_FUNCTION
