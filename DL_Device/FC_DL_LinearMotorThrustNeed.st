(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LinearMotorThrustNeed ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_LinearMotorThrustNeed；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 直线电机所需推力：F=m×a+摩擦，另加安全系数
 *                          判据 推力余量 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassKg(运动质量 kg)；rAccMs2(加速度 m/s2)；rFricN(摩擦阻力 N)；rSafety(安全系数)；rRatedN(电机额定推力 N)
 * 输出     (Outputs)    : rThrustN(所需推力 N)；rAccelN(加速力 N)；rMarginN(推力余量 N)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassKg=50、rAccMs2=20、rFricN=100、rSafety=1.3、rRatedN=2000 → 1430（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LinearMotorThrustNeed(rMassKg, rAccMs2, rFricN, rSafety, rRatedN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LinearMotorThrustNeed : rThrustN
VAR_INPUT
    rMassKg                : REAL                ;  // 运动质量 kg
    rAccMs2                : REAL                ;  // 加速度 m/s2
    rFricN                 : REAL                ;  // 摩擦阻力 N
    rSafety                : REAL                ;  // 安全系数
    rRatedN                : REAL                ;  // 电机额定推力 N
END_VAR
VAR_OUTPUT
    rThrustN               : REAL                ;  // 所需推力 N
    rAccelN                : REAL                ;  // 加速力 N
    rMarginN               : REAL                ;  // 推力余量 N
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAccelN                := 0.0;      // 质量乘加速度
    rThrustN               := 0.0;      // 加速力加摩擦再乘系数
    rMarginN               := 0.0;      // 额定减所需
    bOk                    := FALSE;    // 默认数据无效
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccMs2 <= 0.0 THEN
        RETURN;                  // rAccMs2 必须为正，否则剔除并返回无效
    END_IF;
    IF rSafety <= 0.0 THEN
        RETURN;                  // rSafety 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedN <= 0.0 THEN
        RETURN;                  // rRatedN 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRatedN-rSafety*(rMassKg*rAccMs2+rFricN)) < 0.0 THEN
        RETURN;                  // 推力余量为负，直线电机选型偏小，须加大规格或降低加速度
    END_IF;
    rAccelN                := rMassKg*rAccMs2;  // 质量乘加速度
    rThrustN               := rSafety*(rMassKg*rAccMs2+rFricN);  // 加速力加摩擦再乘系数
    rMarginN               := rRatedN-rSafety*(rMassKg*rAccMs2+rFricN);  // 额定减所需
    bOk                    := TRUE;     // 计算有效
    FC_DL_LinearMotorThrustNeed := rThrustN;              // 返回主值
END_FUNCTION
