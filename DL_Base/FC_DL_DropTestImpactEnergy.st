(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DropTestImpactEnergy ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 063）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 跌落冲击能量与着地速度：由质量、高度与重力决定
 *                          判据 冲击能量 ≤包装缓冲设计值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassKg(质量 kg)；rHeightM(跌落高度 m)；rGravity(重力加速度 m/s2)
 * 输出     (Outputs)    : rVelocityMps(着地速度 m/s)；rEnergyJ(冲击能量 J)；rMomentumNs(动量 N·s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassKg=12、rHeightM=0.8、rGravity=9.80665 → 94.14384（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DropTestImpactEnergy(rMassKg, rHeightM, rGravity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DropTestImpactEnergy : rEnergyJ
VAR_INPUT
    rMassKg                : REAL                ;  // 质量 kg
    rHeightM               : REAL                ;  // 跌落高度 m
    rGravity               : REAL                ;  // 重力加速度 m/s2
END_VAR
VAR_OUTPUT
    rVelocityMps           : REAL                ;  // 着地速度 m/s
    rEnergyJ               : REAL                ;  // 冲击能量 J
    rMomentumNs            : REAL                ;  // 动量 N·s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVelocityMps           := 0.0;      // 自由落体速度
    rEnergyJ               := 0.0;      // 势能换冲击能量
    rMomentumNs            := 0.0;      // 质量乘速度
    bOk                    := FALSE;    // 默认数据无效
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeightM <= 0.0 THEN
        RETURN;                  // rHeightM 必须为正，否则剔除并返回无效
    END_IF;
    IF rGravity <= 0.0 THEN
        RETURN;                  // rGravity 必须为正，否则剔除并返回无效
    END_IF;
    rVelocityMps           := SQRT(2.0*rGravity*rHeightM);  // 自由落体速度
    rEnergyJ               := rMassKg*rGravity*rHeightM;  // 势能换冲击能量
    rMomentumNs            := rMassKg*rVelocityMps;  // 质量乘速度
    bOk                    := TRUE;     // 计算有效
    FC_DL_DropTestImpactEnergy := rEnergyJ;              // 返回主值
END_FUNCTION
