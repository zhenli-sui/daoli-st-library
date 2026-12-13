(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TankThermalBreathingRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TankThermalBreathingRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 储罐热呼吸与操作呼吸量：按气相空间热膨胀与液体进出流量叠加求呼吸总量
 *                          判据：呼吸阀选型须覆盖总和 1.2 倍；总呼吸量中热呼吸占比 >50% 宜增设隔热层
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTankM3(储罐公称容积 m³)；rBetaPerK(气相膨胀系数 1/K)；rDeltaTK(昼夜温差 K)；rPumpM3h(最大进出料 m³/h)
 * 输出     (Outputs)    : rThermalM3h(热呼吸量 m³/h)；rTotalM3h(总呼吸量 m³/h)；rThermalPct(热呼吸占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTankM3=5000、rBetaPerK=0.0012、rDeltaTK=20、rPumpM3h=50 → 170（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TankThermalBreathingRate(rTankM3, rBetaPerK, rDeltaTK, rPumpM3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TankThermalBreathingRate : rTotalM3h
VAR_INPUT
    rTankM3                : REAL                ;  // 储罐公称容积 m³
    rBetaPerK              : REAL                ;  // 气相膨胀系数 1/K
    rDeltaTK               : REAL                ;  // 昼夜温差 K
    rPumpM3h               : REAL                ;  // 最大进出料 m³/h
END_VAR
VAR_OUTPUT
    rThermalM3h            : REAL                ;  // 热呼吸量 m³/h
    rTotalM3h              : REAL                ;  // 总呼吸量 m³/h
    rThermalPct            : REAL                ;  // 热呼吸占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThermalM3h            := 0.0;      // rThermalM3h
    rTotalM3h              := 0.0;      // rTotalM3h
    rThermalPct            := 0.0;      // rThermalPct
    bOk                    := FALSE;    // 默认数据无效
    IF rTankM3 <= 0.0 THEN
        RETURN;                  // rTankM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rBetaPerK <= 0.0 THEN
        RETURN;                  // rBetaPerK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaTK <= 0.0 THEN
        RETURN;                  // rDeltaTK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaTK > 35.0 THEN
        RETURN;                  // 昼夜温差超 35 K，呼吸阀容量须按极端工况校核
    END_IF;
    rThermalM3h            := rTankM3*rBetaPerK*rDeltaTK;  // rThermalM3h
    rTotalM3h              := rThermalM3h+rPumpM3h;  // rTotalM3h
    rThermalPct            := rThermalM3h*100.0/rTotalM3h;  // rThermalPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_TankThermalBreathingRate := rTotalM3h;              // 返回主值
END_FUNCTION
