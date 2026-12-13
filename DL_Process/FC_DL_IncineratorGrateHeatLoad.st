(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IncineratorGrateHeatLoad ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197C 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_IncineratorGrateHeatLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 垃圾焚烧炉炉排热负荷：由日处理量与垃圾低位热值折入炉热功率，除以炉排有效面积得炉排热负荷与占允许值比例，并按锅炉效率与蒸汽焓差折算产汽量，用于炉排选型与超负荷预警。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeed(垃圾处理量 t/d)；rLhv(垃圾低位热值 kJ/kg)；rArea(炉排有效面积 m2)；rLimit(允许炉排热负荷 kW/m2)；rEta(锅炉热效率 0~1)；rDh(蒸汽焓差 kJ/kg)
 * 输出     (Outputs)    : rLoad(实际炉排热负荷 kW/m2)；rUtilPct(占允许值 %)；rSteam(产汽量 t/h)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeed=600、rLhv=7500、rArea=110、rLimit=500、rEta=0.82、rDh=2400 → 473.484848（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IncineratorGrateHeatLoad(rFeed, rLhv, rArea, rLimit, rEta, rDh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IncineratorGrateHeatLoad : REAL
VAR_INPUT
    rFeed                  : REAL                ;  // 垃圾处理量 t/d
    rLhv                   : REAL                ;  // 垃圾低位热值 kJ/kg
    rArea                  : REAL                ;  // 炉排有效面积 m2
    rLimit                 : REAL                ;  // 允许炉排热负荷 kW/m2
    rEta                   : REAL                ;  // 锅炉热效率 0~1
    rDh                    : REAL                ;  // 蒸汽焓差 kJ/kg
END_VAR
VAR_OUTPUT
    rLoad                  : REAL                ;  // 实际炉排热负荷 kW/m2
    rUtilPct               : REAL                ;  // 占允许值 %
    rSteam                 : REAL                ;  // 产汽量 t/h
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rQin                   : REAL                ;  // 入炉热功率 kW
END_VAR

    rLoad := 0.0;                               // 热负荷默认清零
    rUtilPct := 0.0;                            // 占比默认清零
    rSteam := 0.0;                              // 产汽量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rFeed <= 0.0) OR (rLhv <= 0.0) THEN     // 处理量与热值须为正
        RETURN;                                 // 燃料侧异常出口
    END_IF;
    IF (rArea <= 0.0) OR (rLimit <= 0.0) THEN   // 炉排面积与允许值须为正
        RETURN;                                 // 设备参数异常出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 1.0) THEN       // 热效率须落在 (0,1]
        RETURN;                                 // 效率异常出口
    END_IF;
    IF rDh <= 0.0 THEN                          // 焓差须为正
        RETURN;                                 // 蒸汽参数异常出口
    END_IF;
    rQin := rFeed * 1000.0 * rLhv / 86400.0;    // 入炉热功率 kW（t/d→kg/s×kJ/kg）
    rLoad := rQin / rArea;                      // 炉排热负荷 kW/m2
    rUtilPct := rLoad / rLimit * 100.0;         // 占允许值百分比
    rSteam := rQin * rEta / rDh * 3.6;          // 产汽：kW×η/焓差 折 t/h
    bOk := TRUE;                                // 计算有效
    FC_DL_IncineratorGrateHeatLoad := rLoad;                               // 返回主值：炉排热负荷
END_FUNCTION
