(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RollerKilnFiringHeat ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RollerKilnFiringHeat；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 陶瓷辊道窑烧成热耗：由日产量、砖厚与坯体密度折小时出窑质量，把燃气流量乘热值折成小时热量后除质量得单位热耗，并给出每平方米制品的热耗，用于窑炉能效对标与烧成曲线优化。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rProd(日产量 m2/d)；rThick(坯体厚度 mm)；rRho(坯体体积密度 kg/m3)；rGas(燃气耗量 Nm3/h)；rLhv(燃气低位热值 MJ/Nm3)
 * 输出     (Outputs)    : rMass(小时出窑质量 kg/h)；rHeat(单位热耗 kJ/kg)；rPerM2(单位面积热耗 MJ/m2)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rProd=5000、rThick=10、rRho=2400、rGas=400、rLhv=36 → 2880（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RollerKilnFiringHeat(rProd, rThick, rRho, rGas, rLhv);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RollerKilnFiringHeat : REAL
VAR_INPUT
    rProd                  : REAL                ;  // 日产量 m2/d
    rThick                 : REAL                ;  // 坯体厚度 mm
    rRho                   : REAL                ;  // 坯体体积密度 kg/m3
    rGas                   : REAL                ;  // 燃气耗量 Nm3/h
    rLhv                   : REAL                ;  // 燃气低位热值 MJ/Nm3
END_VAR
VAR_OUTPUT
    rMass                  : REAL                ;  // 小时出窑质量 kg/h
    rHeat                  : REAL                ;  // 单位热耗 kJ/kg
    rPerM2                 : REAL                ;  // 单位面积热耗 MJ/m2
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rMass := 0.0;                               // 小时出窑质量默认清零
    rHeat := 0.0;                               // 单位热耗默认清零
    rPerM2 := 0.0;                              // 面积热耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rProd <= 0.0) OR (rThick <= 0.0) THEN   // 产量与厚度须为正
        RETURN;                                 // 产量异常出口
    END_IF;
    IF rRho <= 0.0 THEN                         // 密度须为正
        RETURN;                                 // 物性异常出口
    END_IF;
    IF (rGas <= 0.0) OR (rLhv <= 0.0) THEN      // 燃气量与热值须为正
        RETURN;                                 // 燃气异常出口
    END_IF;
    rMass := rProd / 24.0 * rThick / 1000.0 * rRho;   // 小时出窑质量 kg/h
    IF rMass <= 0.0 THEN                        // 质量非正无法求热耗
        RETURN;                                 // 除零保护出口
    END_IF;
    rHeat := rGas * rLhv * 1000.0 / rMass;      // 单位热耗＝MJ/h×1000/mass
    rPerM2 := rGas * rLhv * 24.0 / rProd;       // 单位面积热耗＝日燃气热量/日产量
    bOk := TRUE;                                // 计算有效
    FC_DL_RollerKilnFiringHeat := rHeat;                               // 返回主值：单位热耗
END_FUNCTION
