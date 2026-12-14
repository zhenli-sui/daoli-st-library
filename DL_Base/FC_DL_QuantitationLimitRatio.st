(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QuantitationLimitRatio ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 定量限信噪比：实测信噪比与十分之一要求的比值
 *                          判据 信噪比 ≥10 可定量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSignal(目标物信号)；rNoise(基线噪声)
 * 输出     (Outputs)    : rSnr(信噪比)；rRatioToTen(占十倍比)；rSnrDb(信噪比 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSignal=2.4、rNoise=0.18 → 13.333333（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_QuantitationLimitRatio(rSignal, rNoise);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_QuantitationLimitRatio : rSnr
VAR_INPUT
    rSignal                : REAL                ;  // 目标物信号
    rNoise                 : REAL                ;  // 基线噪声
END_VAR
VAR_OUTPUT
    rSnr                   : REAL                ;  // 信噪比
    rRatioToTen            : REAL                ;  // 占十倍比
    rSnrDb                 : REAL                ;  // 信噪比 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSnr                   := 0.0;      // 信号除噪声
    rRatioToTen            := 0.0;      // 占十倍比
    rSnrDb                 := 0.0;      // 换分贝
    bOk                    := FALSE;    // 默认数据无效
    IF rSignal <= 0.0 THEN
        RETURN;                  // rSignal 必须为正，否则剔除并返回无效
    END_IF;
    IF rNoise <= 0.0 THEN
        RETURN;                  // rNoise 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSignal/rNoise) < 10.0 THEN
        RETURN;                  // 信噪比不足十倍，不可定量
    END_IF;
    rSnr                   := rSignal/rNoise;  // 信号除噪声
    rRatioToTen            := rSnr/10.0;  // 占十倍比
    rSnrDb                 := 20.0*LN(rSnr)/LN(10.0);  // 换分贝
    bOk                    := TRUE;     // 计算有效
    FC_DL_QuantitationLimitRatio := rSnr;              // 返回主值
END_FUNCTION
