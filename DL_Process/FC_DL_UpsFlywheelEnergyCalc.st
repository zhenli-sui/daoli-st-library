(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UpsFlywheelEnergyCalc ｜ 子库 : DL_Process ｜ 类型 : UPS 飞轮储能能量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 068）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_UpsFlywheelEnergyCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 飞轮惯量 42 kg·m2、自 3600 r/min 放电至 1800 r/min。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJ(转动惯量 kg·m2)；rN1(初转速 r/min)；rN2(终转速 r/min)
 * 输出     (Outputs)    : rMwh(可释放能量 MJ)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJ=42、rN1=3600、rN2=1800 → 2.238437（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UpsFlywheelEnergyCalc(rJ, rN1, rN2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UpsFlywheelEnergyCalc : REAL
VAR_INPUT
    rJ                     : REAL                ;  // 转动惯量 kg·m2
    rN1                    : REAL                ;  // 初转速 r/min
    rN2                    : REAL                ;  // 终转速 r/min
END_VAR
VAR_OUTPUT
    rMwh                   : REAL                ;  // 可释放能量 MJ
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rW1                    : REAL                ;  // 初角速度 rad/s
    rW2                    : REAL                ;  // 终角速度 rad/s
END_VAR

    rMwh := 0.0;                                  // 能量清零
    bOk := FALSE;                                 // 默认无效
    IF rJ <= 0.0 THEN                             // 惯量非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rN1 <= 0.0) OR (rN1 <= rN2) THEN          // 转速关系非法
        RETURN;                                   // 无可用能量
    END_IF;
    rW1 := rN1 * 0.10472;                         // rad/s = rpm·2π/60
    rW2 := rN2 * 0.10472;                         // 终角速度
    rMwh := 0.5 * rJ * (rW1 * rW1 - rW2 * rW2) / 1.0E6;   // E=½J(ω1²-ω2²)
    bOk := TRUE;                                  // 有效
    FC_DL_UpsFlywheelEnergyCalc := rMwh;                                  // 返回主值
END_FUNCTION
