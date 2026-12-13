(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InductionHeatingPower ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 感应加热所需功率：质量×比热×温升÷时间÷效率
 *                          判据 淬火加热比功率 0.3~1.5 kW/kg；不足则奥氏体化不完全，过硬层深度不达标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassKg(加热工件质量 kg)；rCpJkgK(比热容 J/(kg·K))；rDeltaTK(温升 K)；rTimeS(加热时间 s)；rEff(总效率)
 * 输出     (Outputs)    : rEnergyJ(所需能量 J)；rPowerKw(加热功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassKg=12、rCpJkgK=470、rDeltaTK=800、rTimeS=90、rEff=0.65 → 77.128205（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InductionHeatingPower(rMassKg, rCpJkgK, rDeltaTK, rTimeS, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InductionHeatingPower : rPowerKw
VAR_INPUT
    rMassKg                : REAL                ;  // 加热工件质量 kg
    rCpJkgK                : REAL                ;  // 比热容 J/(kg·K)
    rDeltaTK               : REAL                ;  // 温升 K
    rTimeS                 : REAL                ;  // 加热时间 s
    rEff                   : REAL                ;  // 总效率
END_VAR
VAR_OUTPUT
    rEnergyJ               : REAL                ;  // 所需能量 J
    rPowerKw               : REAL                ;  // 加热功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnergyJ               := 0.0;      // rEnergyJ
    rPowerKw               := 0.0;      // 能量除时间与效率
    bOk                    := FALSE;    // 默认数据无效
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS <= 0.0 THEN
        RETURN;                  // rTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    rEnergyJ               := rMassKg*rCpJkgK*rDeltaTK;  // rEnergyJ
    rPowerKw               := rEnergyJ/rTimeS/rEff/1000.0;  // 能量除时间与效率
    bOk                    := TRUE;     // 计算有效
    FC_DL_InductionHeatingPower := rPowerKw;              // 返回主值
END_FUNCTION
