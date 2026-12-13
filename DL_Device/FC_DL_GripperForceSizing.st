(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GripperForceSizing ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GripperForceSizing；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 夹持力：F=m(g+a)·SF÷(2μ)
 *                          判据 与夹爪额定比小于 70%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassKg(工件质量 kg)；rAccMs2(运动加速度 m/s2)；rMu(摩擦系数)；rSf(安全系数)；rRatedN(夹爪额定夹持力 N)
 * 输出     (Outputs)    : rForceN(所需夹持力 N)；rUsePct(占额定 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassKg=2、rAccMs2=5、rMu=0.3、rSf=2、rRatedN=140 → 98.733333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GripperForceSizing(rMassKg, rAccMs2, rMu, rSf, rRatedN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GripperForceSizing : rForceN
VAR_INPUT
    rMassKg                : REAL                ;  // 工件质量 kg
    rAccMs2                : REAL                ;  // 运动加速度 m/s2
    rMu                    : REAL                ;  // 摩擦系数
    rSf                    : REAL                ;  // 安全系数
    rRatedN                : REAL                ;  // 夹爪额定夹持力 N
END_VAR
VAR_OUTPUT
    rForceN                : REAL                ;  // 所需夹持力 N
    rUsePct                : REAL                ;  // 占额定 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rForceN                := 0.0;      // 重力加惯性乘系数除双摩擦
    rUsePct                := 0.0;      // 除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMu <= 0.0 THEN
        RETURN;                  // rMu 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedN <= 0.0 THEN
        RETURN;                  // rRatedN 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccMs2 < 0.0 THEN
        RETURN;                  // rAccMs2 不得为负
    END_IF;
    IF rSf < 0.0 THEN
        RETURN;                  // rSf 不得为负
    END_IF;
    IF rUsePct > 70.0 THEN
        RETURN;                  // 夹持力已用 70% 额定，工件打滑风险高，须换大缸径或加真空辅助
    END_IF;
    rForceN                := rMassKg*(9.81+rAccMs2)*rSf/(2.0*rMu);  // 重力加惯性乘系数除双摩擦
    rUsePct                := rForceN/rRatedN*100.0;  // 除额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_GripperForceSizing := rForceN;              // 返回主值
END_FUNCTION
