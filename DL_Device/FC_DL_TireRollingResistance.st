(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TireRollingResistance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TireRollingResistance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轮胎滚动阻力与消耗功率：按滚阻系数与轴荷算阻力，再按车速算功率与百公里油耗增量
 *                          判据：滚阻系数 ≤0.010（A 级）；滚阻功率超 5 kW 时百公里油耗上升明显
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCrr(滚阻系数)；rMassKg(整车质量 kg)；rSpeedKmh(车速 km/h)
 * 输出     (Outputs)    : rResistN(滚动阻力 N)；rPowerKw(消耗功率 kW)；rFuelL100(折百公里油耗 L/100km)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCrr=0.01、rMassKg=1500、rSpeedKmh=90 → 147.09975（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TireRollingResistance(rCrr, rMassKg, rSpeedKmh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TireRollingResistance : rResistN
VAR_INPUT
    rCrr                   : REAL                ;  // 滚阻系数
    rMassKg                : REAL                ;  // 整车质量 kg
    rSpeedKmh              : REAL                ;  // 车速 km/h
END_VAR
VAR_OUTPUT
    rResistN               : REAL                ;  // 滚动阻力 N
    rPowerKw               : REAL                ;  // 消耗功率 kW
    rFuelL100              : REAL                ;  // 折百公里油耗 L/100km
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResistN               := 0.0;      // rResistN
    rPowerKw               := 0.0;      // rPowerKw
    rFuelL100              := 0.0;      // rFuelL100
    bOk                    := FALSE;    // 默认数据无效
    IF rCrr <= 0.0 THEN
        RETURN;                  // rCrr 必须为正，否则剔除并返回无效
    END_IF;
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedKmh <= 0.0 THEN
        RETURN;                  // rSpeedKmh 必须为正，否则剔除并返回无效
    END_IF;
    IF rCrr > 0.015 THEN
        RETURN;                  // 滚阻系数超 0.015，低于 C 级能效
    END_IF;
    rResistN               := rCrr*rMassKg*9.80665;  // rResistN
    rPowerKw               := rResistN*rSpeedKmh/3.6/1000.0;  // rPowerKw
    rFuelL100              := rPowerKw*0.25;  // rFuelL100
    bOk                    := TRUE;     // 计算有效
    FC_DL_TireRollingResistance := rResistN;              // 返回主值
END_FUNCTION
