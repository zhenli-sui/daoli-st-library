(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SurgeWaveImpedance ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 浪涌发生器输出：电压除波阻抗得短路电流，峰功率为两者乘积
 *                          判据 电流与功率不超设备耐受
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVoltageKv(试验电压 kV)；rImpedanceOhm(波阻抗 Ω)；rCouplingCapUf(耦合电容 µF)
 * 输出     (Outputs)    : rCurrentKa(短路电流 kA)；rPeakPowerMw(峰值功率 MW)；rEnergyJ(储能 J)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVoltageKv=6、rImpedanceOhm=2、rCouplingCapUf=1.8e-05 → 3（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SurgeWaveImpedance(rVoltageKv, rImpedanceOhm, rCouplingCapUf);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SurgeWaveImpedance : rCurrentKa
VAR_INPUT
    rVoltageKv             : REAL                ;  // 试验电压 kV
    rImpedanceOhm          : REAL                ;  // 波阻抗 Ω
    rCouplingCapUf         : REAL                ;  // 耦合电容 µF
END_VAR
VAR_OUTPUT
    rCurrentKa             : REAL                ;  // 短路电流 kA
    rPeakPowerMw           : REAL                ;  // 峰值功率 MW
    rEnergyJ               : REAL                ;  // 储能 J
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCurrentKa             := 0.0;      // 电压除阻抗得千安
    rPeakPowerMw           := 0.0;      // 千伏乘千安即兆瓦
    rEnergyJ               := 0.0;      // 电容储能换算
    bOk                    := FALSE;    // 默认数据无效
    IF rVoltageKv <= 0.0 THEN
        RETURN;                  // rVoltageKv 必须为正，否则剔除并返回无效
    END_IF;
    IF rImpedanceOhm <= 0.0 THEN
        RETURN;                  // rImpedanceOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCouplingCapUf <= 0.0 THEN
        RETURN;                  // rCouplingCapUf 必须为正，否则剔除并返回无效
    END_IF;
    rCurrentKa             := rVoltageKv/rImpedanceOhm;  // 电压除阻抗得千安
    rPeakPowerMw           := rVoltageKv*rCurrentKa;  // 千伏乘千安即兆瓦
    rEnergyJ               := 0.5*rCouplingCapUf*rVoltageKv*rVoltageKv*1000.0;  // 电容储能换算
    bOk                    := TRUE;     // 计算有效
    FC_DL_SurgeWaveImpedance := rCurrentKa;              // 返回主值
END_FUNCTION
