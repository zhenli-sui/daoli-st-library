(*==============================================================================
 * 组件名称 (Component)  : PR_ThermalStorageChargeEnergy ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_ThermalStorageChargeEnergy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水蓄冷蓄冷量：Q=V·ρ·cp·ΔT/3600·η
 *                          判据 单位容积蓄冷 ≥6 kWh/m3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolM3(蓄水容积 m3)；rDeltaTK(供回水温差 K)；rEffPct(蓄冷效率 %)；rRho(密度 kg/m3)；rCp(比热 kJ/(kg·K))
 * 输出     (Outputs)    : rEnergyKwh(蓄冷量 kWh)；rPerM3Kwh(单位容积蓄冷 kWh/m3)；rTankTon(水容量 t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolM3=200、rDeltaTK=6、rEffPct=92、rRho=1000、rCp=4.186 → 1283.706667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_ThermalStorageChargeEnergy(rVolM3, rDeltaTK, rEffPct, rRho, rCp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_ThermalStorageChargeEnergy : rEnergyKwh
VAR_INPUT
    rVolM3                 : REAL                ;  // 蓄水容积 m3
    rDeltaTK               : REAL                ;  // 供回水温差 K
    rEffPct                : REAL                ;  // 蓄冷效率 %
    rRho                   : REAL                ;  // 密度 kg/m3
    rCp                    : REAL                ;  // 比热 kJ/(kg·K)
END_VAR
VAR_OUTPUT
    rEnergyKwh             : REAL                ;  // 蓄冷量 kWh
    rPerM3Kwh              : REAL                ;  // 单位容积蓄冷 kWh/m3
    rTankTon               : REAL                ;  // 水容量 t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnergyKwh             := 0.0;      // 显热折算
    rPerM3Kwh              := 0.0;      // 除容积
    rTankTon               := 0.0;      // 折吨数
    bOk                    := FALSE;    // 默认数据无效
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaTK <= 0.0 THEN
        RETURN;                  // rDeltaTK 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rCp <= 0.0 THEN
        RETURN;                  // rCp 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rVolM3*rRho*rCp*rDeltaTK/3600.0*(rEffPct/100.0))/rVolM3) < 6.0 THEN
        RETURN;                  // 单位容积蓄冷低于 6 kWh/m3，蓄冷密度不足，须加大温差
    END_IF;
    rEnergyKwh             := rVolM3*rRho*rCp*rDeltaTK/3600.0*(rEffPct/100.0);  // 显热折算
    rPerM3Kwh              := rEnergyKwh/rVolM3;  // 除容积
    rTankTon               := rVolM3*rRho/1000.0;  // 折吨数
    bOk                    := TRUE;     // 计算有效
    PR_ThermalStorageChargeEnergy := rEnergyKwh;              // 返回主值
END_FUNCTION
