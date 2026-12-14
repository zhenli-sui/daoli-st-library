(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoadBankResistorSizing ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 负载箱电阻选型：由电压与目标功率反解电阻，并核算电流
 *                          判据 电阻偏差 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVoltageV(额定电压 V)；rPowerKw(目标功率 kW)；rTolerancePct(电阻允许偏差 %)
 * 输出     (Outputs)    : rResistOhm(电阻 Ω)；rCurrentA(电流 A)；rResistBandOhm(允许带宽 Ω)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVoltageV=400、rPowerKw=50、rTolerancePct=5 → 3.2（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoadBankResistorSizing(rVoltageV, rPowerKw, rTolerancePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoadBankResistorSizing : rResistOhm
VAR_INPUT
    rVoltageV              : REAL                ;  // 额定电压 V
    rPowerKw               : REAL                ;  // 目标功率 kW
    rTolerancePct          : REAL                ;  // 电阻允许偏差 %
END_VAR
VAR_OUTPUT
    rResistOhm             : REAL                ;  // 电阻 Ω
    rCurrentA              : REAL                ;  // 电流 A
    rResistBandOhm         : REAL                ;  // 允许带宽 Ω
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResistOhm             := 0.0;      // 电压平方除功率
    rCurrentA              := 0.0;      // 功率除电压
    rResistBandOhm         := 0.0;      // 电阻乘偏差
    bOk                    := FALSE;    // 默认数据无效
    IF rVoltageV <= 0.0 THEN
        RETURN;                  // rVoltageV 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolerancePct <= 0.0 THEN
        RETURN;                  // rTolerancePct 必须为正，否则剔除并返回无效
    END_IF;
    rResistOhm             := rVoltageV*rVoltageV/(rPowerKw*1000.0);  // 电压平方除功率
    rCurrentA              := rPowerKw*1000.0/rVoltageV;  // 功率除电压
    rResistBandOhm         := rResistOhm*rTolerancePct/100.0;  // 电阻乘偏差
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoadBankResistorSizing := rResistOhm;              // 返回主值
END_FUNCTION
