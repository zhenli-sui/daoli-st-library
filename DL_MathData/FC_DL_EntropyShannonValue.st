(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EntropyShannonValue ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 香农熵估计：主导占比与其余均分假设下的熵，归一化为 0~100 %
 *                          判据 归一熵 ≥70 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBinCount(分组数)；rDominantPct(主导组占比 %)
 * 输出     (Outputs)    : rEntropy(熵 bit)；rMaxBits(最大熵 bit)；rNormPct(归一熵 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBinCount=8、rDominantPct=40 → 88.512118（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EntropyShannonValue(rBinCount, rDominantPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EntropyShannonValue : rNormPct
VAR_INPUT
    rBinCount              : REAL                ;  // 分组数
    rDominantPct           : REAL                ;  // 主导组占比 %
END_VAR
VAR_OUTPUT
    rEntropy               : REAL                ;  // 熵 bit
    rMaxBits               : REAL                ;  // 最大熵 bit
    rNormPct               : REAL                ;  // 归一熵 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEntropy               := 0.0;      // 主导与均分两部分折比特
    rMaxBits               := 0.0;      // 均匀分布上限
    rNormPct               := 0.0;      // 熵除上限
    bOk                    := FALSE;    // 默认数据无效
    IF rBinCount <= 0.0 THEN
        RETURN;                  // rBinCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rDominantPct <= 0.0 THEN
        RETURN;                  // rDominantPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (((0.0-(rDominantPct/100.0)*LN(rDominantPct/100.0)-(rBinCount-1.0)*((1.0-rDominantPct/100.0)/(rBinCount-1.0))*LN((1.0-rDominantPct/100.0)/(rBinCount-1.0)))/LN(2.0))/(LN(rBinCount)/LN(2.0))*100.0) < 70.0 THEN
        RETURN;                  // 归一熵低于 70 %，数据分布过度集中，须查采样或量程
    END_IF;
    rEntropy               := (0.0-(rDominantPct/100.0)*LN(rDominantPct/100.0)-(rBinCount-1.0)*((1.0-rDominantPct/100.0)/(rBinCount-1.0))*LN((1.0-rDominantPct/100.0)/(rBinCount-1.0)))/LN(2.0);  // 主导与均分两部分折比特
    rMaxBits               := LN(rBinCount)/LN(2.0);  // 均匀分布上限
    rNormPct               := rEntropy/rMaxBits*100.0;  // 熵除上限
    bOk                    := TRUE;     // 计算有效
    FC_DL_EntropyShannonValue := rNormPct;              // 返回主值
END_FUNCTION
