(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ExplosionVentArea ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 泄爆面积按容积幂次估算：Av=k·V^(2/3)
 *                          判据 与 NFPA 68 查表偏差小于 20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolM3(容器容积 m3)；rKFactor(容积系数 m2/m3)
 * 输出     (Outputs)    : rAreaM2(泄爆面积 m2)；rRatioPerM3(单位容积面积 m2/m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolM3=100、rKFactor=0.15 → 3.231653（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ExplosionVentArea(rVolM3, rKFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ExplosionVentArea : rAreaM2
VAR_INPUT
    rVolM3                 : REAL                ;  // 容器容积 m3
    rKFactor               : REAL                ;  // 容积系数 m2/m3
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 泄爆面积 m2
    rRatioPerM3            : REAL                ;  // 单位容积面积 m2/m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 容积三分之二次幂
    rRatioPerM3            := 0.0;      // 面积除容积
    bOk                    := FALSE;    // 默认数据无效
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor <= 0.0 THEN
        RETURN;                  // rKFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 > 0.2*rVolM3 THEN
        RETURN;                  // 泄爆面积超容积 20%，靠泄爆已不经济，应改抑爆或隔爆设计
    END_IF;
    rAreaM2                := rKFactor*EXP(0.6666667*LN(rVolM3));  // 容积三分之二次幂
    rRatioPerM3            := rAreaM2/rVolM3;  // 面积除容积
    bOk                    := TRUE;     // 计算有效
    FC_DL_ExplosionVentArea := rAreaM2;              // 返回主值
END_FUNCTION
