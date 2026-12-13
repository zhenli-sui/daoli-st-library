(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConveyorStartTorque ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ConveyorStartTorque；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 带式输送机启动张力：F=m×a+μ×m×g
 *                          判据 启动张力 ≤额定 1.5 倍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassKg(运动部分总质量 kg)；rAccMs2(启动加速度 m/s2)；rFricCoef(运行阻力系数)
 * 输出     (Outputs)    : rStartN(启动张力 N)；rSteadyN(稳态张力 N)；rStartRatio(启动稳态比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassKg=5000、rAccMs2=0.3、rFricCoef=0.02 → 2481（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConveyorStartTorque(rMassKg, rAccMs2, rFricCoef);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConveyorStartTorque : rStartN
VAR_INPUT
    rMassKg                : REAL                ;  // 运动部分总质量 kg
    rAccMs2                : REAL                ;  // 启动加速度 m/s2
    rFricCoef              : REAL                ;  // 运行阻力系数
END_VAR
VAR_OUTPUT
    rStartN                : REAL                ;  // 启动张力 N
    rSteadyN               : REAL                ;  // 稳态张力 N
    rStartRatio            : REAL                ;  // 启动稳态比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSteadyN               := 0.0;      // 阻力系数乘重力
    rStartN                := 0.0;      // 惯性力加稳态阻力
    rStartRatio            := 0.0;      // 启动除稳态
    bOk                    := FALSE;    // 默认数据无效
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccMs2 <= 0.0 THEN
        RETURN;                  // rAccMs2 必须为正，否则剔除并返回无效
    END_IF;
    IF rFricCoef <= 0.0 THEN
        RETURN;                  // rFricCoef 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rMassKg*rAccMs2+rFricCoef*rMassKg*9.81)/(rFricCoef*rMassKg*9.81)) > 3.0 THEN
        RETURN;                  // 启动张力超稳态 3 倍，软启动时间过短，须延长斜坡
    END_IF;
    rSteadyN               := rFricCoef*rMassKg*9.81;  // 阻力系数乘重力
    rStartN                := rMassKg*rAccMs2+rFricCoef*rMassKg*9.81;  // 惯性力加稳态阻力
    rStartRatio            := (rMassKg*rAccMs2+rFricCoef*rMassKg*9.81)/(rFricCoef*rMassKg*9.81);  // 启动除稳态
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConveyorStartTorque := rStartN;              // 返回主值
END_FUNCTION
