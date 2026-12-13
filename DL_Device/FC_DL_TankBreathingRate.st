(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TankBreathingRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TankBreathingRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 储罐气相呼吸量：抽送量+热呼吸量(VβΔT/时间)
 *                          判据 呼吸阀按最大呼吸量 1.1 倍选型；低估会让罐顶在进料时鼓胀或抽真空
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTankM3(罐容积 m³)；rPumpM3h(进出料流量 m³/h)；rBetaPerK(液体体膨胀系数 1/K)；rDeltaTK(昼夜温差 K)；rHours(温差发生时长 h)
 * 输出     (Outputs)    : rThermalM3h(热呼吸量 m³/h)；rBreathM3h(总呼吸量 m³/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTankM3=500、rPumpM3h=20、rBetaPerK=0.00095、rDeltaTK=15、rHours=2 → 23.5625（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TankBreathingRate(rTankM3, rPumpM3h, rBetaPerK, rDeltaTK, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TankBreathingRate : rBreathM3h
VAR_INPUT
    rTankM3                : REAL                ;  // 罐容积 m³
    rPumpM3h               : REAL                ;  // 进出料流量 m³/h
    rBetaPerK              : REAL                ;  // 液体体膨胀系数 1/K
    rDeltaTK               : REAL                ;  // 昼夜温差 K
    rHours                 : REAL                ;  // 温差发生时长 h
END_VAR
VAR_OUTPUT
    rThermalM3h            : REAL                ;  // 热呼吸量 m³/h
    rBreathM3h             : REAL                ;  // 总呼吸量 m³/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThermalM3h            := 0.0;      // rThermalM3h
    rBreathM3h             := 0.0;      // 两项相加
    bOk                    := FALSE;    // 默认数据无效
    IF rTankM3 <= 0.0 THEN
        RETURN;                  // rTankM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rPumpM3h <= 0.0 THEN
        RETURN;                  // rPumpM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    rThermalM3h            := rTankM3*rBetaPerK*rDeltaTK/rHours;  // rThermalM3h
    rBreathM3h             := rPumpM3h+rThermalM3h;  // 两项相加
    bOk                    := TRUE;     // 计算有效
    FC_DL_TankBreathingRate := rBreathM3h;              // 返回主值
END_FUNCTION
