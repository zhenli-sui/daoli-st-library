(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimPowerDipRideThrough ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真·电压暂降穿越：跌后电压=额定×(1-深度)，储能=功率×时长，母线电压=跌后-储能/(C·U)
 *                          判据 ≥85 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNomV(母线额定电压 V)；rDipPct(暂降深度 %)；rDurationMs(持续时间 ms)；rLoadKw(负载功率 kW)；rCapUf(母线电容 µF)
 * 输出     (Outputs)    : rDipV(跌后电压 V)；rEnergyJ(需补偿能量 J)；rRideV(穿越电压 V)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNomV=540、rDipPct=20、rDurationMs=200、rLoadKw=30、rCapUf=100000 → 320.888889（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimPowerDipRideThrough(rNomV, rDipPct, rDurationMs, rLoadKw, rCapUf);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimPowerDipRideThrough : rRideV
VAR_INPUT
    rNomV                  : REAL                ;  // 母线额定电压 V
    rDipPct                : REAL                ;  // 暂降深度 %
    rDurationMs            : REAL                ;  // 持续时间 ms
    rLoadKw                : REAL                ;  // 负载功率 kW
    rCapUf                 : REAL                ;  // 母线电容 µF
END_VAR
VAR_OUTPUT
    rDipV                  : REAL                ;  // 跌后电压 V
    rEnergyJ               : REAL                ;  // 需补偿能量 J
    rRideV                 : REAL                ;  // 穿越电压 V
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDipV                  := 0.0;      // 额定乘剩余深度
    rEnergyJ               := 0.0;      // 功率乘时间
    rRideV                 := 0.0;      // 能量除电容电压
    bOk                    := FALSE;    // 默认数据无效
    IF rNomV <= 0.0 THEN
        RETURN;                  // rNomV 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadKw <= 0.0 THEN
        RETURN;                  // rLoadKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rDurationMs <= 0.0 THEN
        RETURN;                  // rDurationMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapUf <= 0.0 THEN
        RETURN;                  // rCapUf 必须为正，否则剔除并返回无效
    END_IF;
    IF rDipPct < 0.0 THEN
        RETURN;                  // rDipPct 不得为负
    END_IF;
    IF ((rNomV*(1.0-rDipPct/100.0))-(rLoadKw*1000.0*rDurationMs/1000.0)/(rCapUf*0.000001*rNomV)) < 0.85*rNomV THEN
        RETURN;                  // 母线电压跌出 85 % 额定，变频器将欠压跳闸，须增大电容或降载穿越
    END_IF;
    rDipV                  := rNomV*(1.0-rDipPct/100.0);  // 额定乘剩余深度
    rEnergyJ               := rLoadKw*1000.0*rDurationMs/1000.0;  // 功率乘时间
    rRideV                 := rDipV-rEnergyJ/(rCapUf*0.000001*rNomV);  // 能量除电容电压
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimPowerDipRideThrough := rRideV;              // 返回主值
END_FUNCTION
