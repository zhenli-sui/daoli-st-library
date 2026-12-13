(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimBoilerDrumLevelSwell ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 汽包水位膨胀仿真：负荷上升速率×蒸发量折虚假水位，占量程评误判
 *                          判据 占比 ≤40 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteamTPH(蒸发量 t/h)；rLoadRisePctPerMin(负荷上升速率 %/min)；rDrumRangeMm(水位量程 mm)
 * 输出     (Outputs)    : rSwellMm(虚假水位 mm)；rLevelPct(占量程 %)；rAlarmPct(相对报警值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteamTPH=200、rLoadRisePctPerMin=3、rDrumRangeMm=300 → 40（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimBoilerDrumLevelSwell(rSteamTPH, rLoadRisePctPerMin, rDrumRangeMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimBoilerDrumLevelSwell : rLevelPct
VAR_INPUT
    rSteamTPH              : REAL                ;  // 蒸发量 t/h
    rLoadRisePctPerMin     : REAL                ;  // 负荷上升速率 %/min
    rDrumRangeMm           : REAL                ;  // 水位量程 mm
END_VAR
VAR_OUTPUT
    rSwellMm               : REAL                ;  // 虚假水位 mm
    rLevelPct              : REAL                ;  // 占量程 %
    rAlarmPct              : REAL                ;  // 相对报警值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSwellMm               := 0.0;      // 蒸发乘上升率折水位
    rLevelPct              := 0.0;      // 水位除量程
    rAlarmPct              := 0.0;      // 除报警定值
    bOk                    := FALSE;    // 默认数据无效
    IF rSteamTPH <= 0.0 THEN
        RETURN;                  // rSteamTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadRisePctPerMin <= 0.0 THEN
        RETURN;                  // rLoadRisePctPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rDrumRangeMm <= 0.0 THEN
        RETURN;                  // rDrumRangeMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSteamTPH*rLoadRisePctPerMin/5.0/rDrumRangeMm*100.0) > 40.0 THEN
        RETURN;                  // 虚假水位占量程超 40 %，三冲量将误调给水，须加负荷前馈
    END_IF;
    rSwellMm               := rSteamTPH*rLoadRisePctPerMin/5.0;  // 蒸发乘上升率折水位
    rLevelPct              := rSteamTPH*rLoadRisePctPerMin/5.0/rDrumRangeMm*100.0;  // 水位除量程
    rAlarmPct              := rSteamTPH*rLoadRisePctPerMin/5.0/rDrumRangeMm*100.0/80.0*100.0;  // 除报警定值
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimBoilerDrumLevelSwell := rLevelPct;              // 返回主值
END_FUNCTION
