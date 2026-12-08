(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessAuxLoadRatioCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   储能系统辅助功耗占比计算（空调/消防/BMS/照明）。
 *   辅助功耗占比 = 辅电电量 / 总放电电量，是储能电站效率的真实扣减项。
 *   典型值 3~8%；超过 10% 通常是空调长期满负荷或伴热误开。
 *   输出占比与折算年损耗电量，供能效诊断定位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据储能电站综合效率（RTE）分解中辅助功耗项的一般口径
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 辅电功率 0..500 kW；放电电量 0..1000000 kWh；时长 1..8760 h
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rAuxPowerKw        : REAL   ｜ 辅助设备总功率 kW
// [IN  ] rDischargeKwh      : REAL   ｜ 统计期放电电量 kWh
// [IN  ] rPeriodHour        : REAL   ｜ 统计期时长 h
// [OUT ] rAuxKwh            : REAL   ｜ 辅电耗电 kWh
// [OUT ] rRatioPct          : REAL   ｜ 占比 %
// [OUT ] rAnnualLossKwh     : REAL   ｜ 年化损耗 kWh
// [OUT ] nGrade             : INT    ｜ 0 正常/1 偏高/2 异常
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: aux_kwh = P*t；ratio = aux/discharge*100；annual = aux/t*8760
// 调用示例 / usage:
//   bOk := FC_DL_BessAuxLoadRatioCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BessAuxLoadRatioCalc : BOOL
VAR_INPUT
    rAuxPowerKw    : REAL   ;  // 辅助设备总功率 kW
    rDischargeKwh  : REAL   ;  // 统计期放电电量 kWh
    rPeriodHour    : REAL   ;  // 统计期时长 h

END_VAR
VAR_OUTPUT
    rAuxKwh        : REAL   ;  // 辅电耗电 kWh
    rRatioPct      : REAL   ;  // 占比 %
    rAnnualLossKwh : REAL   ;  // 年化损耗 kWh
    nGrade         : INT    ;  // 0 正常/1 偏高/2 异常
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR CONSTANT
    DL_R1                : REAL   := 8.0        ;  // 偏高阈值 %
    DL_R2                : REAL   := 10.0       ;  // 异常阈值 %
    DL_HOURS_YEAR        : REAL   := 8760.0     ;  // 每年小时数
    DL_PCT               : REAL   := 100.0      ;  // 百分比满值

END_VAR
    bOk := FALSE;
    rAuxKwh := 0.0;
    rRatioPct := 0.0;
    rAnnualLossKwh := 0.0;
    nGrade := 0;

    IF rAuxPowerKw < 0.0 OR rAuxPowerKw > 500.0 THEN
        RETURN;
    END_IF;
    IF rDischargeKwh <= 0.0 THEN
        RETURN;
    END_IF;
    IF rPeriodHour <= 0.0 OR rPeriodHour > DL_HOURS_YEAR THEN
        RETURN;
    END_IF;

    // 辅电耗电 = 平均功率 × 时长
    rAuxKwh := rAuxPowerKw * rPeriodHour;
    rRatioPct := rAuxKwh / rDischargeKwh * DL_PCT;

    // 年化：按统计期均值折算到全年
    rAnnualLossKwh := rAuxKwh / rPeriodHour * DL_HOURS_YEAR;

    // 分级：8% 偏高，10% 异常（后者通常意味着空调策略有问题）
    IF rRatioPct >= DL_R2 THEN
        nGrade := 2;
    ELSIF rRatioPct >= DL_R1 THEN
        nGrade := 1;
    ELSE
        nGrade := 0;
    END_IF;

    bOk := TRUE;
    FC_DL_BessAuxLoadRatioCalc := bOk;
END_FUNCTION
