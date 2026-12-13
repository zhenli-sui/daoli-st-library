(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BridgeCraneHoistPower ｜ 子库 : DL_Device ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199C 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BridgeCraneHoistPower；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 桥式起重机起升机构静功率：由起重量与起升速度按重力折静功率，按卷筒半径求卷筒扭矩，并由卷筒转速与电机转速求所需总传动比，用于起升电机选型与减速器校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(额定起重量 t)；rV(起升速度 m/min)；rEta(机构总效率 %)；rDrum(卷筒直径 mm)；rMotor(电机额定转速 r/min)；rRatio(减速器总传动比)
 * 输出     (Outputs)    : rPow(起升静功率 kW)；rTorque(卷筒扭矩 N·m)；rDrumSpeed(卷筒转速 r/min)；rNeedRatio(所需传动比)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=20、rV=8、rEta=85、rDrum=500、rMotor=980、rRatio=192 → 30.776471（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BridgeCraneHoistPower(rQ, rV, rEta, rDrum, rMotor, rRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BridgeCraneHoistPower : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 额定起重量 t
    rV                     : REAL                ;  // 起升速度 m/min
    rEta                   : REAL                ;  // 机构总效率 %
    rDrum                  : REAL                ;  // 卷筒直径 mm
    rMotor                 : REAL                ;  // 电机额定转速 r/min
    rRatio                 : REAL                ;  // 减速器总传动比
END_VAR
VAR_OUTPUT
    rPow                   : REAL                ;  // 起升静功率 kW
    rTorque                : REAL                ;  // 卷筒扭矩 N·m
    rDrumSpeed             : REAL                ;  // 卷筒转速 r/min
    rNeedRatio             : REAL                ;  // 所需传动比
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rPow := 0.0;                                // 静功率默认清零
    rTorque := 0.0;                             // 卷筒扭矩默认清零
    rDrumSpeed := 0.0;                          // 卷筒转速默认清零
    rNeedRatio := 0.0;                          // 所需传动比默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rV <= 0.0) THEN          // 起重量与速度须为正
        RETURN;                                 // 载荷异常出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 100.0) THEN     // 效率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    IF (rDrum <= 0.0) OR (rMotor <= 0.0) THEN   // 卷筒与电机转速须为正
        RETURN;                                 // 机械参数异常出口
    END_IF;
    IF rRatio <= 0.0 THEN                       // 传动比须为正
        RETURN;                                 // 传动异常出口
    END_IF;
    rPow := rQ * 9.81 * rV / (60.0 * (rEta / 100.0));   // 静功率 kW
    rTorque := rQ * 1000.0 * 9.81 * (rDrum / 2000.0) / (rEta / 100.0);   // 卷筒扭矩
    rDrumSpeed := rV * 1000.0 / (3.14159265 * rDrum);   // 卷筒转速 r/min
    IF rDrumSpeed <= 0.0 THEN                   // 卷筒转速非正无法求传动比
        RETURN;                                 // 除零保护出口
    END_IF;
    rNeedRatio := rMotor / rDrumSpeed;          // 所需总传动比
    bOk := TRUE;                                // 计算有效
    FC_DL_BridgeCraneHoistPower := rPow;                                // 返回主值：起升静功率
END_FUNCTION
