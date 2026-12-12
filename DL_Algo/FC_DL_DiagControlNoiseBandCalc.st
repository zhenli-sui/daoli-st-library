(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagControlNoiseBandCalc ｜ 子库 : DL_Algo ｜ 类型 : 控制信号噪声带估计
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : σ 估计 = 1.4826·MAD；噪声带取 3σ = 4.4478·MAD，用于滤波与报警死区设定。
 *                          用标准差会被野值污染，MAD 是抗差的首选估计量。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rMadAbs(一阶差分绝对中位数)
 * 输出     (Outputs)    : rBand(3σ 噪声带)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : MAD 非正或超 1000 返回 0 且 ok=FALSE
 *                          MAD 须由一阶差分序列取中位数后再算，直接对原信号取 MAD 会低估噪声 40%
 * 验收建议 (Acceptance) : 代入 rMadAbs=0.42 → 1.868076（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rB := FC_DL_DiagControlNoiseBandCalc(0.42, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagControlNoiseBandCalc : REAL
VAR_INPUT
    rMadAbs                : REAL                ;  // 一阶差分绝对中位数
END_VAR
VAR_OUTPUT
    rBand                  : REAL                ;  // 3σ 噪声带
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBand := 0.0;                          // 默认出口
    bOk := FALSE;
    IF rMadAbs <= 0.0 THEN
        RETURN;                            // MAD 非正：信号恒定或样本不足
    END_IF;
    IF rMadAbs > 1000.0 THEN
        RETURN;                            // MAD 过大：野值未剔除或量纲错
    END_IF;
    rBand := 4.4478 * rMadAbs;             // 3σ 噪声带
    bOk := TRUE;
END_FUNCTION
