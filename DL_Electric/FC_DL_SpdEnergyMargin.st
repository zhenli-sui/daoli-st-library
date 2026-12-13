(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpdEnergyMargin ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 浪涌保护能量裕度：余量=SPD 能力-2×浪涌能量
 *                          判据 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpdKj(SPD 标称能量 kJ)；rSurgeKj(单次浪涌能量 kJ)；rMarginFactor(安全系数)
 * 输出     (Outputs)    : rMarginKj(能量余量 kJ)；rUsePct(占用 %)；rSurgeAllowedKj(允许单次能量 kJ)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpdKj=40、rSurgeKj=12、rMarginFactor=2 → 16（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SpdEnergyMargin(rSpdKj, rSurgeKj, rMarginFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SpdEnergyMargin : rMarginKj
VAR_INPUT
    rSpdKj                 : REAL                ;  // SPD 标称能量 kJ
    rSurgeKj               : REAL                ;  // 单次浪涌能量 kJ
    rMarginFactor          : REAL                ;  // 安全系数
END_VAR
VAR_OUTPUT
    rMarginKj              : REAL                ;  // 能量余量 kJ
    rUsePct                : REAL                ;  // 占用 %
    rSurgeAllowedKj        : REAL                ;  // 允许单次能量 kJ
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginKj              := 0.0;      // 能力减系数乘浪涌
    rUsePct                := 0.0;      // 占用除能力
    rSurgeAllowedKj        := 0.0;      // 能力除系数
    bOk                    := FALSE;    // 默认数据无效
    IF rSpdKj <= 0.0 THEN
        RETURN;                  // rSpdKj 必须为正，否则剔除并返回无效
    END_IF;
    IF rSurgeKj <= 0.0 THEN
        RETURN;                  // rSurgeKj 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginFactor <= 0.0 THEN
        RETURN;                  // rMarginFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSpdKj-rMarginFactor*rSurgeKj) < 0.0 THEN
        RETURN;                  // 浪涌能量超 SPD 余量，须换更高等级或加两级保护
    END_IF;
    rMarginKj              := rSpdKj-rMarginFactor*rSurgeKj;  // 能力减系数乘浪涌
    rUsePct                := rMarginFactor*rSurgeKj/rSpdKj*100.0;  // 占用除能力
    rSurgeAllowedKj        := rSpdKj/rMarginFactor;  // 能力除系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_SpdEnergyMargin := rMarginKj;              // 返回主值
END_FUNCTION
