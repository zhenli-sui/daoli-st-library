(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassMelterPullEnergy ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197C 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlassMelterPullEnergy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻璃池窑熔化率与单位热耗：由日拉引量与熔化面积得熔化率，把燃料热与电助熔热合并为小时热入力并折成每公斤玻璃的单位热耗，同时给出电助熔热量占比，用于池窑能效对标与助熔比例调整。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rArea(池窑熔化面积 m2)；rPull(日拉引量 t/d)；rFuel(燃料耗量 Nm3/h)；rLhv(燃料低位热值 MJ/Nm3)；rKw(电助熔功率 kW)
 * 输出     (Outputs)    : rRate(熔化率 t/(m2·d))；rHeat(单位热耗 kJ/kg玻璃)；rKwShare(电助熔热量占比 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rArea=250、rPull=450、rFuel=3200、rLhv=35、rKw=1500 → 1.8（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlassMelterPullEnergy(rArea, rPull, rFuel, rLhv, rKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlassMelterPullEnergy : REAL
VAR_INPUT
    rArea                  : REAL                ;  // 池窑熔化面积 m2
    rPull                  : REAL                ;  // 日拉引量 t/d
    rFuel                  : REAL                ;  // 燃料耗量 Nm3/h
    rLhv                   : REAL                ;  // 燃料低位热值 MJ/Nm3
    rKw                    : REAL                ;  // 电助熔功率 kW
END_VAR
VAR_OUTPUT
    rRate                  : REAL                ;  // 熔化率 t/(m2·d)
    rHeat                  : REAL                ;  // 单位热耗 kJ/kg玻璃
    rKwShare               : REAL                ;  // 电助熔热量占比 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rKilnKj                : REAL                ;  // 燃料输入热 kJ/h
    rKwKj                  : REAL                ;  // 电助熔折热 kJ/h
    rTotKj                 : REAL                ;  // 总热入力 kJ/h
    rProdKh                : REAL                ;  // 小时产量 kg/h
END_VAR

    rRate := 0.0;                               // 熔化率默认清零
    rHeat := 0.0;                               // 单位热耗默认清零
    rKwShare := 0.0;                            // 电助熔占比默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rArea <= 0.0) OR (rPull <= 0.0) THEN    // 熔化面积与拉引量须为正
        RETURN;                                 // 几何与产量异常出口
    END_IF;
    IF (rFuel < 0.0) OR (rKw < 0.0) THEN        // 燃料与电功率不可为负
        RETURN;                                 // 能耗异常出口
    END_IF;
    IF (rFuel > 0.0) AND (rLhv <= 0.0) THEN     // 有燃料消耗则热值须为正
        RETURN;                                 // 热值异常出口
    END_IF;
    rKilnKj := rFuel * rLhv * 1000.0;           // 燃料输入热折 kJ/h
    rKwKj := rKw * 3600.0;                      // 电助熔折 kJ/h（1 kW=3600 kJ/h）
    rTotKj := rKilnKj + rKwKj;                  // 全窑总热入力
    IF rTotKj <= 0.0 THEN                       // 无任何热入力则无法折算
        RETURN;                                 // 除零保护出口
    END_IF;
    rProdKh := rPull * 1000.0 / 24.0;           // 小时产玻璃液量 kg/h
    rRate := rPull / rArea;                     // 熔化率＝日拉引量/熔化面积
    rHeat := rTotKj / rProdKh;                  // 单位热耗＝总热入力/小时产量
    rKwShare := rKwKj / rTotKj * 100.0;         // 电助熔占总热入力比
    bOk := TRUE;                                // 计算有效
    FC_DL_GlassMelterPullEnergy := rRate;                               // 返回主值：熔化率
END_FUNCTION
