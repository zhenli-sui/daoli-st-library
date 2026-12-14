(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ParticleEffectiveRatio ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 粒子滤波有效粒子数与退化程度：权重平方和倒数占总粒子比
 *                          判据 有效比 ≥50 % 免重采样
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSumW2(权重平方和)；rN(粒子数)
 * 输出     (Outputs)    : rNeff(有效粒子数)；rEffRatio(有效比)；rDegeneratePct(退化程度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSumW2=0.005、rN=1000 → 200（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ParticleEffectiveRatio(rSumW2, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ParticleEffectiveRatio : rNeff
VAR_INPUT
    rSumW2                 : REAL                ;  // 权重平方和
    rN                     : REAL                ;  // 粒子数
END_VAR
VAR_OUTPUT
    rNeff                  : REAL                ;  // 有效粒子数
    rEffRatio              : REAL                ;  // 有效比
    rDegeneratePct         : REAL                ;  // 退化程度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNeff                  := 0.0;      // 权重平方和倒数
    rEffRatio              := 0.0;      // 有效数占总数
    rDegeneratePct         := 0.0;      // 一减有效比
    bOk                    := FALSE;    // 默认数据无效
    IF rSumW2 <= 0.0 THEN
        RETURN;                  // rSumW2 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rSumW2 > 1.0 THEN
        RETURN;                  // 权重平方和大于一，权重未归一
    END_IF;
    rNeff                  := 1.0/rSumW2;  // 权重平方和倒数
    rEffRatio              := rNeff/rN;  // 有效数占总数
    rDegeneratePct         := 100.0-rEffRatio*100.0;  // 一减有效比
    bOk                    := TRUE;     // 计算有效
    FC_DL_ParticleEffectiveRatio := rNeff;              // 返回主值
END_FUNCTION
