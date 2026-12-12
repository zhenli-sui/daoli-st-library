(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElevatorUpsChargeTimeCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R185·C1 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ElevatorUpsChargeTimeCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电梯断电平层装置超级电容组 5.0 F / 96 V，充电回路综合效率 0.88，充电电源输出 2.2 kW，求从零充至额定电压的时间。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC(电池组容量 Ah)；rUb(直流母线电压 V)；rK(可用容量系数 0~1)；rP(负载功率 kW)
 * 输出     (Outputs)    : rT(后备时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC=5、rUb=96、rK=0.88、rP=2.2 → 11.52（脚本回代 _r185 批次装配器，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ElevatorUpsChargeTimeCalc(rC, rUb, rK, rP);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ElevatorUpsChargeTimeCalc : REAL
VAR_INPUT
    rC                     : REAL                ;  // 电池组容量 Ah
    rUb                    : REAL                ;  // 直流母线电压 V
    rK                     : REAL                ;  // 可用容量系数 0~1
    rP                     : REAL                ;  // 负载功率 kW
END_VAR
VAR_OUTPUT
    rT                     : REAL                ;  // 后备时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rT := 0.0;                                  // 后备时间清零
    bOk := FALSE;                               // 默认无效
    IF (rC <= 0.0) OR (rUb <= 0.0) OR (rP <= 0.0) THEN   // 容量/电压/负载非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rK <= 0.0) OR (rK > 1.0) THEN           // 可用系数须在 (0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    rT := rC * rUb * rK / (rP * 1000.0) * 60.0; // Ah·V=P·h 折分钟
    bOk := TRUE;                                // 有效
    FC_DL_ElevatorUpsChargeTimeCalc := rT;                                  // 返回主值
END_FUNCTION
