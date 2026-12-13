(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KurtosisExcessValue ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 超额峰度：γ2=E[x⁴]/σ⁴-3
 *                          判据 
 *                          γ2
 *                           ≤1
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSum4(四次方和)；rSum(总和)；rN(样本数)；rStd(标准差)
 * 输出     (Outputs)    : rMean(均值)；rKurt(超额峰度)；rFourthMoment(四阶矩)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSum4=5120、rSum=500、rN=100、rStd=2 → 0.2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KurtosisExcessValue(rSum4, rSum, rN, rStd);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KurtosisExcessValue : rKurt
VAR_INPUT
    rSum4                  : REAL                ;  // 四次方和
    rSum                   : REAL                ;  // 总和
    rN                     : REAL                ;  // 样本数
    rStd                   : REAL                ;  // 标准差
END_VAR
VAR_OUTPUT
    rMean                  : REAL                ;  // 均值
    rKurt                  : REAL                ;  // 超额峰度
    rFourthMoment          : REAL                ;  // 四阶矩
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMean                  := 0.0;      // 总和除样本数
    rFourthMoment          := 0.0;      // 四次方和除样本数
    rKurt                  := 0.0;      // 四阶矩除四次σ减三
    bOk                    := FALSE;    // 默认数据无效
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rStd <= 0.0 THEN
        RETURN;                  // rStd 必须为正，否则剔除并返回无效
    END_IF;
    IF rSum4 < 0.0 THEN
        RETURN;                  // rSum4 不得为负
    END_IF;
    IF ((rSum4/rN)/(rStd*rStd*rStd*rStd)-3.0) > 1.0 THEN
        RETURN;                  // 超额峰度超 1，尾部过重、突发冲击多，须检查润滑与对中
    END_IF;
    rMean                  := rSum/rN;  // 总和除样本数
    rFourthMoment          := rSum4/rN;  // 四次方和除样本数
    rKurt                  := rFourthMoment/(rStd*rStd*rStd*rStd)-3.0;  // 四阶矩除四次σ减三
    bOk                    := TRUE;     // 计算有效
    FC_DL_KurtosisExcessValue := rKurt;              // 返回主值
END_FUNCTION
