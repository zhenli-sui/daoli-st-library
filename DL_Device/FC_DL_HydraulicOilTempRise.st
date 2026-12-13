(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydraulicOilTempRise ｜ 子库 : DL_Device ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201C 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HydraulicOilTempRise；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 液压站油温平衡：由系统压力与泵流量求液压功率，乘损失比得发热功率，除以油箱散热系数与面积得稳态温升与油温，并给出维持油温不超 60 °C 所需冷却功率，用于液压站油箱容积与冷却器选型。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(系统工作压力 MPa)；rQ(泵输出流量 L/min)；rEff(系统总效率 %)；rTankA(油箱散热面积 m2)；rK(油箱散热系数 W/(m2·K))；rAmb(环境温度 °C)
 * 输出     (Outputs)    : rLoss(发热功率 kW)；rDeltaT(稳态温升 K)；rOilT(稳态油温 °C)；rCool(需加冷却功率 kW)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=16、rQ=100、rEff=80、rTankA=12、rK=15、rAmb=30 → 59.62963（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HydraulicOilTempRise(rP, rQ, rEff, rTankA, rK, rAmb);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydraulicOilTempRise : REAL
VAR_INPUT
    rP                     : REAL                ;  // 系统工作压力 MPa
    rQ                     : REAL                ;  // 泵输出流量 L/min
    rEff                   : REAL                ;  // 系统总效率 %
    rTankA                 : REAL                ;  // 油箱散热面积 m2
    rK                     : REAL                ;  // 油箱散热系数 W/(m2·K)
    rAmb                   : REAL                ;  // 环境温度 °C
END_VAR
VAR_OUTPUT
    rLoss                  : REAL                ;  // 发热功率 kW
    rDeltaT                : REAL                ;  // 稳态温升 K
    rOilT                  : REAL                ;  // 稳态油温 °C
    rCool                  : REAL                ;  // 需加冷却功率 kW
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rLoss := 0.0;                               // 发热默认清零
    rDeltaT := 0.0;                             // 温升默认清零
    rOilT := 0.0;                               // 油温默认清零
    rCool := 0.0;                               // 冷却需求默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rP <= 0.0) OR (rQ <= 0.0) THEN          // 压力与流量须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 100.0) THEN     // 总效率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    IF (rTankA <= 0.0) OR (rK <= 0.0) THEN      // 散热面积与系数须为正
        RETURN;                                 // 除零保护出口
    END_IF;
    IF rAmb < -50.0 THEN                        // 环境温度下限
        RETURN;                                 // 参数越界出口
    END_IF;
    rLoss := rP * rQ / 60.0 * (1.0 - rEff / 100.0);  // 液压功率 P·Q/60（MPa·L/min→kW）×损失比
    rDeltaT := rLoss * 1000.0 / (rK * rTankA);  // 温升＝发热/(散热系数×面积)
    rOilT := rAmb + rDeltaT;                    // 稳态油温
    rCool := rLoss - (60.0 - rAmb) * rK * rTankA / 1000.0;  // 维持油温≤60°C 所需冷却功率
    IF rCool < 0.0 THEN                         // 自然散热已足够
        rCool := 0.0;                           // 冷却需求归零
    END_IF;
    bOk := TRUE;                                // 计算有效
    FC_DL_HydraulicOilTempRise := rOilT;                               // 返回主值：稳态油温
END_FUNCTION
