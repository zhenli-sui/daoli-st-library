(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasticExtrudGearPumpMatch
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑挤出（熔体齿轮泵匹配）
 * 功能 (Function)       :
 *   熔体齿轮泵转速匹配：按目标产量反算泵转速，并校验泵是否被高速限位卡住。
 *   齿轮泵的意义是把"螺杆波动"从压力上切掉，但一旦需要转速超过上限，波动会回来，
 *   很多现场不知道"泵已到顶"，还在调螺杆。
 * 溯源 (Origin)         : 道莅自研 · 依据 <熔体齿轮泵选型手册> 第 3 节排量与容积效率 与 <挤出生产线调试规程> 泵段
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 排量 cm3/r、转速 r/min、产量 kg/h、熔体密度 g/cm3
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rTargetKgH    目标产量 [kg/h]
//   rDispCm3Rev   泵排量 [cm3/r]
//   rDensityGcm3  熔体密度 [g/cm3]（PP 0.74~0.76、PE 0.75~0.78）
//   rVolEff       容积效率 [0~1]（新泵 0.95，磨损后下降）
//   rRpmMax       泵最高转速 [r/min]
// 计算口径 / formula:
//   rev_per_h = (target×1000 / density) / (disp × eff)     需要的每小时转数
//   rpm_need  = rev_per_h / 60
//   load      = rpm_need / rpm_max × 100                    泵转速负载率
// 调用示例 / usage:
//   rRpm := FC_DL_PlasticExtrudGearPumpMatch(rTargetKgH := 220.0, rDispCm3Rev := 63.0,
//           rDensityGcm3 := 0.75, rVolEff := 0.95, rRpmMax := 120.0,
//           rLoadPct => rLoad, bSaturated => bSat);
// 扫描周期 / 按需（换规格或调产量时）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasticExtrudGearPumpMatch : REAL
VAR_INPUT
    rTargetKgH    : REAL;  // 目标产量 [kg/h]
    rDispCm3Rev   : REAL;  // 排量 [cm3/r]
    rDensityGcm3  : REAL;  // 熔体密度 [g/cm3]
    rVolEff       : REAL;  // 容积效率 [0~1]
    rRpmMax       : REAL;  // 最高转速 [r/min]
END_VAR
VAR_OUTPUT
    rLoadPct      : REAL;  // 转速负载率 [%]
    bSaturated    : BOOL;  // TRUE = 泵转速到顶，压力波动将回来
END_VAR
VAR CONSTANT
    DL_1000  : REAL := 1000.0;
    DL_60    : REAL := 60.0;
    DL_100   : REAL := 100.0;
    DL_ZERO  : REAL := 0.0001;
END_VAR
VAR
    rVolCm3H : REAL;
    rRevH    : REAL;
    rRpm     : REAL;
END_VAR

// 段 1｜预置
rLoadPct := 0.0;
bSaturated := FALSE;
rRpm := 0.0;

// 段 2｜体积流量与转速
IF (rDensityGcm3 > DL_ZERO) AND (rDispCm3Rev > DL_ZERO) AND (rVolEff > DL_ZERO) THEN
    rVolCm3H := rTargetKgH * DL_1000 / rDensityGcm3;
    rRevH := rVolCm3H / (rDispCm3Rev * rVolEff);
    rRpm := rRevH / DL_60;
    IF rRpmMax > DL_ZERO THEN
        rLoadPct := rRpm / rRpmMax * DL_100;
        IF rRpm >= rRpmMax THEN
            bSaturated := TRUE;
        END_IF;
    END_IF;
END_IF;

FC_DL_PlasticExtrudGearPumpMatch := rRpm;
END_FUNCTION
