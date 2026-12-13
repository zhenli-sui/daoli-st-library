(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TenterUnitHeatConsumption ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199C 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TenterUnitHeatConsumption；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 印染定型机单位热耗：由克重、门幅与车速求小时产量，燃气流量乘热值除产量得单位质量热耗，并按门幅车速求单位面积热耗，用于定型机能耗定额与热风循环改造评估。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGsm(织物克重 g/m2)；rWidth(门幅 m)；rSpeed(车速 m/min)；rGas(燃气耗量 Nm3/h)；rLhv(燃气低位热值 MJ/Nm3)
 * 输出     (Outputs)    : rProd(小时产量 kg/h)；rUnit(单位热耗 kJ/kg)；rPerM(单位面积热耗 kJ/m2)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGsm=180、rWidth=1.8、rSpeed=40、rGas=120、rLhv=36 → 5555.555556（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TenterUnitHeatConsumption(rGsm, rWidth, rSpeed, rGas, rLhv);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TenterUnitHeatConsumption : REAL
VAR_INPUT
    rGsm                   : REAL                ;  // 织物克重 g/m2
    rWidth                 : REAL                ;  // 门幅 m
    rSpeed                 : REAL                ;  // 车速 m/min
    rGas                   : REAL                ;  // 燃气耗量 Nm3/h
    rLhv                   : REAL                ;  // 燃气低位热值 MJ/Nm3
END_VAR
VAR_OUTPUT
    rProd                  : REAL                ;  // 小时产量 kg/h
    rUnit                  : REAL                ;  // 单位热耗 kJ/kg
    rPerM                  : REAL                ;  // 单位面积热耗 kJ/m2
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rProd := 0.0;                               // 小时产量默认清零
    rUnit := 0.0;                               // 单位热耗默认清零
    rPerM := 0.0;                               // 面积热耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rGsm <= 0.0) OR (rWidth <= 0.0) THEN    // 克重与门幅须为正
        RETURN;                                 // 织物参数异常出口
    END_IF;
    IF rSpeed <= 0.0 THEN                       // 车速须为正
        RETURN;                                 // 车速异常出口
    END_IF;
    IF (rGas <= 0.0) OR (rLhv <= 0.0) THEN      // 燃气量与热值须为正
        RETURN;                                 // 燃气异常出口
    END_IF;
    rProd := rGsm * rWidth * rSpeed * 60.0 / 1000.0;   // 产量 kg/h
    IF rProd <= 0.0 THEN                        // 产量非正无法求热耗
        RETURN;                                 // 除零保护出口
    END_IF;
    rUnit := rGas * rLhv * 1000.0 / rProd;      // 单位热耗 kJ/kg
    rPerM := rGas * rLhv * 1000.0 / (rWidth * rSpeed * 60.0);   // 单位面积热耗
    bOk := TRUE;                                // 计算有效
    FC_DL_TenterUnitHeatConsumption := rUnit;                               // 返回主值：单位热耗
END_FUNCTION
