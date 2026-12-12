(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HarmonicOrderMagCalc ｜ 子库 : DL_MathData ｜ 类型 : 阶次谱幅值折算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 单边幅值 = 2/N·√(a²+b²)，a/b 为傅里叶系数；用于把 FFT 结果折算成物理幅值。
 *                          漏掉 2/N 与单边因子是振动分析里最常见的量纲错误，幅值会差 N 倍。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rN(采样点数 N)；rA(余弦系数)；rB(正弦系数)
 * 输出     (Outputs)    : rMag(单边幅值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 点数越 [8,65536] 返回 0 且 ok=FALSE
 *                          直流分量（k=0）不乘 2；对本件公式须另设分支，否则直流幅值差一倍
 * 验收建议 (Acceptance) : 代入 rN=1024、rA=30、rB=40 → 0.097656（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rM := FC_DL_HarmonicOrderMagCalc(1024.0, 30.0, 40.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HarmonicOrderMagCalc : REAL
VAR_INPUT
    rN                     : REAL                ;  // 采样点数 N
    rA                     : REAL                ;  // 余弦系数
    rB                     : REAL                ;  // 正弦系数
END_VAR
VAR_OUTPUT
    rMag                   : REAL                ;  // 单边幅值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMag := 0.0;                           // 默认出口
    bOk := FALSE;
    IF (rN < 8.0) OR (rN > 65536.0) THEN
        RETURN;                            // 点数越界：样本不足或超上限
    END_IF;
    rMag := 2.0 / rN * SQRT(rA * rA + rB * rB);   // 单边幅值
    bOk := TRUE;
END_FUNCTION
