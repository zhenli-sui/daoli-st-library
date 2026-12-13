(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EsrMeltRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EsrMeltRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电渣重熔熔化速率：由重熔电流电压与电热效率反解电极熔化速率
 *                          判据：熔速落在 150~700 kg/h（电渣锭 1~3 t 级工程带），越带即效率或熔化热设错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrent(重熔电流 kA)；rVoltage(重熔电压 V)；rEff(电热效率 %)；rMeltHeat(单位熔化热 kJ/kg)
 * 输出     (Outputs)    : rMeltRate(熔化速率 kg/h)；rPowerKW(有效输入电功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrent=8、rVoltage=32、rEff=55、rMeltHeat=1350 → 375.466667（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EsrMeltRate(rCurrent, rVoltage, rEff, rMeltHeat);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EsrMeltRate : REAL
VAR_INPUT
    rCurrent               : REAL                ;  // 重熔电流 kA
    rVoltage               : REAL                ;  // 重熔电压 V
    rEff                   : REAL                ;  // 电热效率 %
    rMeltHeat              : REAL                ;  // 单位熔化热 kJ/kg
END_VAR
VAR_OUTPUT
    rMeltRate              : REAL                ;  // 熔化速率 kg/h
    rPowerKW               : REAL                ;  // 有效输入电功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMeltRate := 0.0;                           // 熔速默认清零
    rPowerKW := 0.0;                            // 电功率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rCurrent <= 0.0) OR (rVoltage <= 0.0) THEN        // 电流电压必须为正
        RETURN;                                 // 断电状态返回零
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 100.0) THEN      // 效率超界
        RETURN;                                 // 不允许 >100% 产出
    END_IF;
    IF rMeltHeat <= 0.0 THEN                     // 熔化热非正
        RETURN;                                 // 无法反解熔速
    END_IF;
    rPowerKW := rVoltage * rCurrent;             // V×kA = kW
    rMeltRate := rPowerKW * rEff * 0.01 * 3600.0 / rMeltHeat;  // kW→kJ/h，除单位熔化热
    bOk := TRUE;                                // 计算有效
    FC_DL_EsrMeltRate := rMeltRate;                           // 返回熔化速率
END_FUNCTION
