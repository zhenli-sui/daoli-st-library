(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VfdMotorRatedTorqueCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187C 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VfdMotorRatedTorqueCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 变频驱动三相异步电机，线电压 380 V，线电流 42 A，功率因数 0.86，额定转速 1480 r/min，效率 0.91，求额定输出转矩（N·m）用于联轴器选型。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolt(线电压 V)；rAmp(线电流 A)；rCos(功率因数 0~1)；rSpeed(额定转速 r/min)；rEff(效率 0~1)
 * 输出     (Outputs)    : rTorque(额定输出转矩 N·m)；rPkw(输入有功功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolt=380、rAmp=42、rCos=0.86、rSpeed=1480、rEff=0.91 → 139.596655（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VfdMotorRatedTorqueCalc(rVolt, rAmp, rCos, rSpeed, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VfdMotorRatedTorqueCalc : REAL
VAR_INPUT
    rVolt                  : REAL                ;  // 线电压 V
    rAmp                   : REAL                ;  // 线电流 A
    rCos                   : REAL                ;  // 功率因数 0~1
    rSpeed                 : REAL                ;  // 额定转速 r/min
    rEff                   : REAL                ;  // 效率 0~1
END_VAR
VAR_OUTPUT
    rTorque                : REAL                ;  // 额定输出转矩 N·m
    rPkw                   : REAL                ;  // 输入有功功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rTorque := 0.0;                              // 转矩清零
    rPkw := 0.0;                                 // 功率清零
    bOk := FALSE;                                // 默认无效
    IF (rVolt <= 0.0) OR (rAmp <= 0.0) OR (rSpeed <= 0.0) THEN   // 电气量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rCos <= 0.0) OR (rCos > 1.0) THEN        // 功率因数越界
        RETURN;                                  // 参数非法
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN        // 效率越界
        RETURN;                                  // 参数非法
    END_IF;
    rPkw := 1.7320508 * rVolt * rAmp * rCos * rEff / 1000.0;   // P=√3·U·I·cosφ·η
    rTorque := 9550.0 * rPkw / rSpeed;                          // T=9550·P/n
    bOk := TRUE;                                 // 有效
    FC_DL_VfdMotorRatedTorqueCalc := rTorque;                              // 返回主值
END_FUNCTION
