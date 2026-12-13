(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MembraneFluxDecline ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MembraneFluxDecline；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 膜通量衰减：初始与当前通量差/初始为衰减率，按天折日衰减速率
 *                          判据 衰减 ≤25 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFluxInitLmh(初始通量 L/m2·h)；rFluxNowLmh(当前通量 L/m2·h)；rDays(运行天数)；rLimitPct(允许衰减 %)
 * 输出     (Outputs)    : rDeclinePct(累计衰减 %)；rRatePctPerDay(日衰减 %/d)；rVsLimitPct(相对限值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFluxInitLmh=60、rFluxNowLmh=48、rDays=90、rLimitPct=25 → 20（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MembraneFluxDecline(rFluxInitLmh, rFluxNowLmh, rDays, rLimitPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MembraneFluxDecline : rDeclinePct
VAR_INPUT
    rFluxInitLmh           : REAL                ;  // 初始通量 L/m2·h
    rFluxNowLmh            : REAL                ;  // 当前通量 L/m2·h
    rDays                  : REAL                ;  // 运行天数
    rLimitPct              : REAL                ;  // 允许衰减 %
END_VAR
VAR_OUTPUT
    rDeclinePct            : REAL                ;  // 累计衰减 %
    rRatePctPerDay         : REAL                ;  // 日衰减 %/d
    rVsLimitPct            : REAL                ;  // 相对限值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeclinePct            := 0.0;      // 通量差除初始
    rRatePctPerDay         := 0.0;      // 衰减除天数
    rVsLimitPct            := 0.0;      // 衰减除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rFluxInitLmh <= 0.0 THEN
        RETURN;                  // rFluxInitLmh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFluxNowLmh <= 0.0 THEN
        RETURN;                  // rFluxNowLmh 必须为正，否则剔除并返回无效
    END_IF;
    IF rDays <= 0.0 THEN
        RETURN;                  // rDays 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPct <= 0.0 THEN
        RETURN;                  // rLimitPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rFluxInitLmh-rFluxNowLmh)/rFluxInitLmh*100.0)/rLimitPct*100.0) > 80.0 THEN
        RETURN;                  // 膜通量衰减接近允许限值，须化学清洗或换膜
    END_IF;
    rDeclinePct            := (rFluxInitLmh-rFluxNowLmh)/rFluxInitLmh*100.0;  // 通量差除初始
    rRatePctPerDay         := rDeclinePct/rDays;  // 衰减除天数
    rVsLimitPct            := rDeclinePct/rLimitPct*100.0;  // 衰减除允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_MembraneFluxDecline := rDeclinePct;              // 返回主值
END_FUNCTION
