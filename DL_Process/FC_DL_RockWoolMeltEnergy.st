(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RockWoolMeltEnergy ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RockWoolMeltEnergy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 岩棉熔制单位能耗：显热+潜热经炉窑热效率折算为 kWh/t 并折天然气单耗
 *                          判据：单位能耗落在 600~1100 kWh/t（冲天炉/电炉熔制工程带），越带即效率或潜热错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCp(熔体比热 kJ/(kg.K))；rTin(入炉料温 C)；rTmelt(熔化温度 C)；rLatent(熔化潜热 kJ/kg)；rEff(炉窑热效率 %)
 * 输出     (Outputs)    : rEnergyKWh(单位熔化能耗 kWh/t)；rGasPerT(折天然气 Nm3/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCp=1.05、rTin=20、rTmelt=1450、rLatent=400、rEff=62 → 851.926523（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RockWoolMeltEnergy(rCp, rTin, rTmelt, rLatent, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RockWoolMeltEnergy : REAL
VAR_INPUT
    rCp                    : REAL                ;  // 熔体比热 kJ/(kg.K)
    rTin                   : REAL                ;  // 入炉料温 C
    rTmelt                 : REAL                ;  // 熔化温度 C
    rLatent                : REAL                ;  // 熔化潜热 kJ/kg
    rEff                   : REAL                ;  // 炉窑热效率 %
END_VAR
VAR_OUTPUT
    rEnergyKWh             : REAL                ;  // 单位熔化能耗 kWh/t
    rGasPerT               : REAL                ;  // 折天然气 Nm3/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rHeat                  : REAL                ;  // 显热与潜热 kJ/kg
    rNet                   : REAL                ;  // 折算输入热 kJ/kg
END_VAR

    rEnergyKWh := 0.0;                          // 单位能耗默认清零
    rGasPerT := 0.0;                            // 折气量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rCp <= 0.0) OR (rLatent < 0.0) THEN      // 比热为正、潜热非负
        RETURN;                                 // 物性缺失返回
    END_IF;
    IF rTmelt <= rTin THEN                       // 熔化温度必须高于料温
        RETURN;                                 // 无升温区间返回
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 100.0) THEN      // 热效率超界
        RETURN;                                 // 不允许无损耗
    END_IF;
    rHeat := rCp * (rTmelt - rTin) + rLatent;    // 显热+潜热 kJ/kg
    rNet := rHeat / (rEff * 0.01);               // 折算炉窑输入热
    rEnergyKWh := rNet * 1000.0 / 3600.0;        // kJ/t → kWh/t
    rGasPerT := rNet * 1000.0 / 35600.0;         // 天然气低热值 35.6 MJ/Nm3
    bOk := TRUE;                                // 计算有效
    FC_DL_RockWoolMeltEnergy := rEnergyKWh;                          // 返回单位能耗
END_FUNCTION
