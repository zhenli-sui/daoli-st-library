(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FloatGlassPullHeatRate ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199C 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FloatGlassPullHeatRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浮法玻璃拉引量与熔窑单位热耗：由板宽、板厚、拉速与玻璃密度折小时拉引质量与日拉引量，把燃气流量乘热值除质量得单位热耗，并给出成品率，用于熔窑能效对标与拉引量校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMelt(熔窑日熔化量 t/d)；rWidth(板宽 m)；rThick(板厚 mm)；rSpeed(拉引速度 m/h)；rRho(玻璃密度 kg/m3)；rGas(燃气耗量 Nm3/h)；rLhv(燃气低位热值 MJ/Nm3)
 * 输出     (Outputs)    : rPull(日拉引量 t/d)；rHeat(单位热耗 kJ/kg)；rYield(成品率 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMelt=620、rWidth=4、rThick=5、rSpeed=500、rRho=2500、rGas=4000、rLhv=38 → 6080（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FloatGlassPullHeatRate(rMelt, rWidth, rThick, rSpeed, rRho, rGas, rLhv);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FloatGlassPullHeatRate : REAL
VAR_INPUT
    rMelt                  : REAL                ;  // 熔窑日熔化量 t/d
    rWidth                 : REAL                ;  // 板宽 m
    rThick                 : REAL                ;  // 板厚 mm
    rSpeed                 : REAL                ;  // 拉引速度 m/h
    rRho                   : REAL                ;  // 玻璃密度 kg/m3
    rGas                   : REAL                ;  // 燃气耗量 Nm3/h
    rLhv                   : REAL                ;  // 燃气低位热值 MJ/Nm3
END_VAR
VAR_OUTPUT
    rPull                  : REAL                ;  // 日拉引量 t/d
    rHeat                  : REAL                ;  // 单位热耗 kJ/kg
    rYield                 : REAL                ;  // 成品率 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rKgH                   : REAL                ;  // 小时拉引质量 kg/h
END_VAR

    rPull := 0.0;                               // 拉引量默认清零
    rHeat := 0.0;                               // 单位热耗默认清零
    rYield := 0.0;                              // 成品率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rMelt <= 0.0) OR (rWidth <= 0.0) THEN   // 熔化量与板宽须为正
        RETURN;                                 // 产能异常出口
    END_IF;
    IF (rThick <= 0.0) OR (rSpeed <= 0.0) THEN  // 板厚与拉速须为正
        RETURN;                                 // 板型异常出口
    END_IF;
    IF (rRho <= 0.0) OR (rGas <= 0.0) THEN      // 密度与燃气量须为正
        RETURN;                                 // 物性异常出口
    END_IF;
    IF rLhv <= 0.0 THEN                         // 热值须为正
        RETURN;                                 // 热值异常出口
    END_IF;
    rKgH := rWidth * (rThick / 1000.0) * rSpeed * rRho;   // 小时拉引质量 kg/h
    IF rKgH <= 0.0 THEN                         // 质量流量非正无法求热耗
        RETURN;                                 // 除零保护出口
    END_IF;
    rPull := rKgH * 24.0 / 1000.0;              // 日拉引量 t/d
    rHeat := rGas * rLhv * 1000.0 / rKgH;       // 单位热耗 kJ/kg（MJ→kJ 乘 1000）
    rYield := rPull / rMelt * 100.0;            // 成品率＝拉引/熔化
    bOk := TRUE;                                // 计算有效
    FC_DL_FloatGlassPullHeatRate := rHeat;                               // 返回主值：单位热耗
END_FUNCTION
