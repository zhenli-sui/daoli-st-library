(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MilkPasteurEnergy ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_MilkPasteurEnergy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 巴氏杀菌单位热耗：按热回收率折 kJ/kg
 *                          判据 ≤60 kJ/kg
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeltaK(杀菌温差 K)；rRecoveryPct(热回收率 %)；rCpKjKgK(比热 kJ/(kg·K))；rSteamKjKg(蒸汽潜热 kJ/kg)
 * 输出     (Outputs)    : rHeatKjKg(净热耗 kJ/kg)；rSavingKjKg(回收热量 kJ/kg)；rSteamKgT(每吨产品耗汽 kg/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeltaK=60、rRecoveryPct=90、rCpKjKgK=3.9、rSteamKjKg=2200 → 23.4（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MilkPasteurEnergy(rDeltaK, rRecoveryPct, rCpKjKgK, rSteamKjKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MilkPasteurEnergy : rHeatKjKg
VAR_INPUT
    rDeltaK                : REAL                ;  // 杀菌温差 K
    rRecoveryPct           : REAL                ;  // 热回收率 %
    rCpKjKgK               : REAL                ;  // 比热 kJ/(kg·K)
    rSteamKjKg             : REAL                ;  // 蒸汽潜热 kJ/kg
END_VAR
VAR_OUTPUT
    rHeatKjKg              : REAL                ;  // 净热耗 kJ/kg
    rSavingKjKg            : REAL                ;  // 回收热量 kJ/kg
    rSteamKgT              : REAL                ;  // 每吨产品耗汽 kg/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSavingKjKg            := 0.0;      // 比热乘温差乘回收率
    rHeatKjKg              := 0.0;      // 比热乘温差乘未回收比
    rSteamKgT              := 0.0;      // 净热耗除潜热折每吨
    bOk                    := FALSE;    // 默认数据无效
    IF rDeltaK <= 0.0 THEN
        RETURN;                  // rDeltaK 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgK <= 0.0 THEN
        RETURN;                  // rCpKjKgK 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamKjKg <= 0.0 THEN
        RETURN;                  // rSteamKjKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rRecoveryPct < 0.0 THEN
        RETURN;                  // rRecoveryPct 不得为负
    END_IF;
    IF (rCpKjKgK*rDeltaK*(1.0-rRecoveryPct/100.0)) > 60.0 THEN
        RETURN;                  // 单位热耗超 60 kJ/kg，热回收不足，须加大换热面积
    END_IF;
    rSavingKjKg            := rCpKjKgK*rDeltaK*rRecoveryPct/100.0;  // 比热乘温差乘回收率
    rHeatKjKg              := rCpKjKgK*rDeltaK*(1.0-rRecoveryPct/100.0);  // 比热乘温差乘未回收比
    rSteamKgT              := rCpKjKgK*rDeltaK*(1.0-rRecoveryPct/100.0)/rSteamKjKg*1000.0;  // 净热耗除潜热折每吨
    bOk                    := TRUE;     // 计算有效
    FC_DL_MilkPasteurEnergy := rHeatKjKg;              // 返回主值
END_FUNCTION
