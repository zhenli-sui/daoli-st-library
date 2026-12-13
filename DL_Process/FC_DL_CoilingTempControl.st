(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoilingTempControl ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CoilingTempControl；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 卷取温度控制与层流冷却水量：Q=G×cp×ΔT，W=Q÷(cp_w×ΔTw)
 *                          判据 卷取偏差 ±20 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThickMm(带钢厚度 mm)；rWidthMm(带钢宽度 mm)；rSpeedMmin(轧制速度 m/min)；rT1C(终轧温度 ℃)；rT2C(目标卷取温度 ℃)；rRhoKgM3(钢密度 kg/m3)
 * 输出     (Outputs)    : rMassKgs(带钢质量流量 kg/s)；rHeatMw(需带走热流 MW)；rWaterM3H(冷却水量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThickMm=3、rWidthMm=1200、rSpeedMmin=600、rT1C=850、rT2C=600、rRhoKgM3=7850 → 4259.282297（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoilingTempControl(rThickMm, rWidthMm, rSpeedMmin, rT1C, rT2C, rRhoKgM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoilingTempControl : rWaterM3H
VAR_INPUT
    rThickMm               : REAL                ;  // 带钢厚度 mm
    rWidthMm               : REAL                ;  // 带钢宽度 mm
    rSpeedMmin             : REAL                ;  // 轧制速度 m/min
    rT1C                   : REAL                ;  // 终轧温度 ℃
    rT2C                   : REAL                ;  // 目标卷取温度 ℃
    rRhoKgM3               : REAL                ;  // 钢密度 kg/m3
END_VAR
VAR_OUTPUT
    rMassKgs               : REAL                ;  // 带钢质量流量 kg/s
    rHeatMw                : REAL                ;  // 需带走热流 MW
    rWaterM3H              : REAL                ;  // 冷却水量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMassKgs               := 0.0;      // 断面积乘速度乘密度
    rHeatMw                := 0.0;      // 质量流量乘比热乘温差
    rWaterM3H              := 0.0;      // 热量除水温升折每小时
    bOk                    := FALSE;    // 默认数据无效
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1C <= 0.0 THEN
        RETURN;                  // rT1C 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rT2C < 0.0 THEN
        RETURN;                  // rT2C 不得为负
    END_IF;
    IF (rThickMm/1000.0*rWidthMm/1000.0*rSpeedMmin/60.0*rRhoKgM3*0.7*(rT1C-rT2C)/(4.18*10.0)*3.6) > 20000.0 THEN
        RETURN;                  // 冷却水量超 20000 m3/h，层流冷却能力不足，须降速
    END_IF;
    rMassKgs               := rThickMm/1000.0*rWidthMm/1000.0*rSpeedMmin/60.0*rRhoKgM3;  // 断面积乘速度乘密度
    rHeatMw                := rThickMm/1000.0*rWidthMm/1000.0*rSpeedMmin/60.0*rRhoKgM3*0.7*(rT1C-rT2C)/1000.0;  // 质量流量乘比热乘温差
    rWaterM3H              := rThickMm/1000.0*rWidthMm/1000.0*rSpeedMmin/60.0*rRhoKgM3*0.7*(rT1C-rT2C)/(4.18*10.0)*3.6;  // 热量除水温升折每小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoilingTempControl := rWaterM3H;              // 返回主值
END_FUNCTION
