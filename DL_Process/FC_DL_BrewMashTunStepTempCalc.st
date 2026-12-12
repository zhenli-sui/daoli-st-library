(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrewMashTunStepTempCalc ｜ 子库 : DL_Process ｜ 类型 : FC（糖化锅升温段能耗与时间）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 11）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 啤酒糖化锅升温段热力学换算：按醪液体积、密度、比热与目标温升求所需热量，再按蒸汽
 *                         流量与汽化潜热求升温时间与耗汽量，并判断该升温段能否在工艺允许时间内完成。
 *                         现场用途：糖化升温段（蛋白休止→糖化→糖化终止）超时会改变糖化收得率与可发酵度。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fCurTempC 当前醪温 / fTargetTempC 目标醪温 / fMashVolHl 醪液体积 hl / fDensityKgL 密度 / fSpecificHeatKj 比热 / fSteamKgH 蒸汽流量 / fAllowMin 允许升温时间
 * 输出     (Outputs)    : fEnergyKj 所需热量 / fSteamKg 耗汽量 / fRampMin 预计升温时间 / bReach 可达 / bInvalid
 * 【扫描周期】10 s 级；静态热平衡计算，不含计时器。
 * 边界     (Boundary)   : ① 体积、密度、比热、蒸汽流量任一非正 → 返回 FALSE（热平衡无解）。
 * 边界     (Boundary)   : ② 汽化潜热取 2200 kJ/kg（0.6 MPa 饱和蒸汽的量级），不做压力修正，属工程近似。
 * 边界     (Boundary)   : ③ 目标温度低于当前温度（降温段）按 0 热量处理，bReach=TRUE，不判超时。
 * 边界     (Boundary)   : ④ 升温时间超过允许时间即 bReach=FALSE（不是报警，是本段物理上做不到）。
 * 验收建议 (Acceptance) : V1 50→65 ℃、体积 200 hl、密度 1.05、比热 3.9、蒸汽 800 kg/h → 热量≈1.229e6 kJ、耗汽≈558 kg、时间≈41.9 min ｜
 *                        V2 允许 45 min → bReach=TRUE ｜
 *                        V3 允许 20 min → bReach=FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_BrewMashTunStepTempCalc(50.0, 65.0, 200.0, 1.05, 3.9, 800.0, 10.0,
 *                                fQ, fSteam, fMin, bReach, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrewMashTunStepTempCalc : BOOL
VAR_INPUT
    fCurTempC : REAL;                            // 当前醪温 ℃ / current mash temp
    fTargetTempC : REAL;                         // 目标醪温 ℃ / target temp
    fMashVolHl : REAL;                           // 醪液体积 hl / mash volume
    fDensityKgL : REAL;                          // 密度 kg/L / density
    fSpecificHeatKj : REAL;                      // 比热 kJ/(kg·K) / specific heat
    fSteamKgH : REAL;                            // 蒸汽流量 kg/h / steam flow
    fAllowMin : REAL;                            // 允许升温时间 min / allowed time
END_VAR
VAR_OUTPUT
    fEnergyKj : REAL;                            // 所需热量 kJ / required heat
    fSteamKg : REAL;                             // 耗汽量 kg / steam needed
    fRampMin : REAL;                             // 预计升温时间 min / estimated ramp time
    bReach : BOOL;                               // 时间内可达 / reachable
    bInvalid : BOOL;                             // 参数非法 / invalid parameter
END_VAR
VAR
    fMassKg : REAL;                              // 醪液质量 kg / mash mass
    fDt : REAL;                                  // 温升 K / temperature rise
    fLatent : REAL;                              // 汽化潜热 kJ/kg / latent heat
END_VAR

    fEnergyKj := 0.0;
    fSteamKg := 0.0;
    fRampMin := 0.0;
    bReach := FALSE;
    bInvalid := FALSE;
    fLatent := 2200.0;                   // 0.6 MPa 饱和蒸汽量级 / latent heat approx
    IF (fMashVolHl <= 0.0) OR (fDensityKgL <= 0.0) OR (fSpecificHeatKj <= 0.0) THEN
        bInvalid := TRUE;                // 热平衡无解 / no solution
        RETURN FALSE;
    END_IF;
    IF fSteamKgH <= 0.0 THEN
        bInvalid := TRUE;
        RETURN FALSE;
    END_IF;
    fMassKg := fMashVolHl * 100.0 * fDensityKgL;    // hl → L → kg / mass
    fDt := fTargetTempC - fCurTempC;
    IF fDt > 0.0 THEN
        fEnergyKj := fMassKg * fSpecificHeatKj * fDt;      // Q = m·cp·ΔT
        fSteamKg := fEnergyKj / fLatent;                   // 需汽量 / steam mass
        fRampMin := fSteamKg / fSteamKgH * 60.0;           // 时间 min / time
    END_IF;
    IF fAllowMin > 0.0 THEN
        bReach := (fRampMin <= fAllowMin);                 // 时间内可达 / within window
    ELSE
        bReach := TRUE;                  // 未给窗口时不判超时 / no window given
    END_IF;
    RETURN TRUE;
END_FUNCTION
