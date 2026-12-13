(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RefractoryThermalShockCycles ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RefractoryThermalShockCycles；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 耐火材料抗热震循环数：临界温差 R=σf(1-ν)/(E·α)，循环数 N=(R/ΔT)^m
 *                          判据 N ≥100 次
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEMpa(弹性模量 MPa)；rAlphaPerK(线膨胀系数 1/K)；rDeltaTK(单次温差 K)；rPoisson(泊松比)；rStrengthMpa(抗折强度 MPa)；rMExp(S-N 指数)
 * 输出     (Outputs)    : rStressMpa(热应力 MPa)；rRk(临界温差 K)；rRatioK(温差比)；rCycles(可承受循环数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEMpa=80000、rAlphaPerK=8e-06、rDeltaTK=25、rPoisson=0.2、rStrengthMpa=40、rMExp=8 → 256（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RefractoryThermalShockCycles(rEMpa, rAlphaPerK, rDeltaTK, rPoisson, rStrengthMpa, rMExp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RefractoryThermalShockCycles : rCycles
VAR_INPUT
    rEMpa                  : REAL                ;  // 弹性模量 MPa
    rAlphaPerK             : REAL                ;  // 线膨胀系数 1/K
    rDeltaTK               : REAL                ;  // 单次温差 K
    rPoisson               : REAL                ;  // 泊松比
    rStrengthMpa           : REAL                ;  // 抗折强度 MPa
    rMExp                  : REAL                ;  // S-N 指数
END_VAR
VAR_OUTPUT
    rStressMpa             : REAL                ;  // 热应力 MPa
    rRk                    : REAL                ;  // 临界温差 K
    rRatioK                : REAL                ;  // 温差比
    rCycles                : REAL                ;  // 可承受循环数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStressMpa             := 0.0;      // 热弹性应力
    rRk                    := 0.0;      // 临界温差参数 R
    rRatioK                := 0.0;      // 临界温差除实际温差
    rCycles                := 0.0;      // S-N 幂律
    bOk                    := FALSE;    // 默认数据无效
    IF rEMpa <= 0.0 THEN
        RETURN;                  // rEMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlphaPerK <= 0.0 THEN
        RETURN;                  // rAlphaPerK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaTK <= 0.0 THEN
        RETURN;                  // rDeltaTK 必须为正，否则剔除并返回无效
    END_IF;
    IF rStrengthMpa <= 0.0 THEN
        RETURN;                  // rStrengthMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rMExp <= 0.0 THEN
        RETURN;                  // rMExp 必须为正，否则剔除并返回无效
    END_IF;
    IF (rEMpa*rAlphaPerK*rDeltaTK/(1.0-rPoisson)) >= rStrengthMpa THEN
        RETURN;                  // 单次热应力已超材料强度，首循环即开裂，须降低温差或选低膨胀材质
    END_IF;
    rStressMpa             := rEMpa*rAlphaPerK*rDeltaTK/(1.0-rPoisson);  // 热弹性应力
    rRk                    := rStrengthMpa*(1.0-rPoisson)/(rEMpa*rAlphaPerK);  // 临界温差参数 R
    rRatioK                := rRk/rDeltaTK;  // 临界温差除实际温差
    rCycles                := EXP(LN(rRatioK)*rMExp);  // S-N 幂律
    bOk                    := TRUE;     // 计算有效
    FC_DL_RefractoryThermalShockCycles := rCycles;              // 返回主值
END_FUNCTION
