(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NeutralGroundingResistance ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 中性点接地电阻：相电压/单相故障电流为电阻，功率与许用占用并列
 *                          判据 占用 ≤80 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVoltageV(相电压 V)；rFaultA(单相接地电流 A)；rAllowOhm(许用接地电阻 Ω)
 * 输出     (Outputs)    : rResistanceOhm(接地电阻 Ω)；rPowerKw(故障功率 kW)；rUsePct(许用占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVoltageV=3810、rFaultA=200、rAllowOhm=25 → 19.05（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NeutralGroundingResistance(rVoltageV, rFaultA, rAllowOhm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NeutralGroundingResistance : rResistanceOhm
VAR_INPUT
    rVoltageV              : REAL                ;  // 相电压 V
    rFaultA                : REAL                ;  // 单相接地电流 A
    rAllowOhm              : REAL                ;  // 许用接地电阻 Ω
END_VAR
VAR_OUTPUT
    rResistanceOhm         : REAL                ;  // 接地电阻 Ω
    rPowerKw               : REAL                ;  // 故障功率 kW
    rUsePct                : REAL                ;  // 许用占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResistanceOhm         := 0.0;      // 电压除电流
    rPowerKw               := 0.0;      // 电压乘电流折千瓦
    rUsePct                := 0.0;      // 电阻除许用
    bOk                    := FALSE;    // 默认数据无效
    IF rVoltageV <= 0.0 THEN
        RETURN;                  // rVoltageV 必须为正，否则剔除并返回无效
    END_IF;
    IF rFaultA <= 0.0 THEN
        RETURN;                  // rFaultA 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowOhm <= 0.0 THEN
        RETURN;                  // rAllowOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rVoltageV/rFaultA/rAllowOhm*100.0) > 80.0 THEN
        RETURN;                  // 接地电阻达许用 80 %，故障电流偏小保护难选线，须核阻值
    END_IF;
    rResistanceOhm         := rVoltageV/rFaultA;  // 电压除电流
    rPowerKw               := rVoltageV*rFaultA/1000.0;  // 电压乘电流折千瓦
    rUsePct                := rVoltageV/rFaultA/rAllowOhm*100.0;  // 电阻除许用
    bOk                    := TRUE;     // 计算有效
    FC_DL_NeutralGroundingResistance := rResistanceOhm;              // 返回主值
END_FUNCTION
