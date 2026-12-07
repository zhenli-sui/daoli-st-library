(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasticExtrudScrewWearIndex
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑挤出（螺杆磨损）
 * 功能 (Function)       :
 *   螺杆磨损指数：同转速下比产量下降 + 同比能耗上升 双指标加权。磨损后的螺杆漏流增大，
 *   表现为"转速一样但产量掉了、吨电耗涨了"，单看一个指标无法与原料批次变化区分。
 * 溯源 (Origin)         : 道莅自研 · 依据 <单螺杆挤出机维护手册> 第 6 节螺杆间隙与漏流 与 <塑料机械能效测试方法> 第 4 章比能耗
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 产量 kg/h、转速 r/min、功率 kW；基准取新机同规格标定值；指数 0 = 全新，100 = 报废
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rOutKgH      实际产量 [kg/h]
//   rScrewRpm    螺杆转速 [r/min]
//   rPowerKw     主机实际功率 [kW]
//   rRefKgHPerRpm 新机标定比产量 [(kg/h)/(r/min)]
//   rRefKwhPerKg  新机标定比能耗 [kWh/kg]
//   rWearLimit    报废指数阈值（常取 60~80）
// 计算口径 / formula:
//   q_spec = out / rpm                          实际比产量
//   e_spec = power / out                        实际比能耗
//   idx    = 100 × (0.6×(1 - q_spec/q_ref) + 0.4×(e_spec/e_ref - 1))，夹到 0~100
// 调用示例 / usage:
//   rIdx := FC_DL_PlasticExtrudScrewWearIndex(rOutKgH := 165.0, rScrewRpm := 95.0,
//           rPowerKw := 62.0, rRefKgHPerRpm := 1.95, rRefKwhPerKg := 0.34,
//           rWearLimit := 70.0, bReplace => bReplace);
// 扫描周期 / 按班（每班末用当班均值算一次，避免瞬时波动）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasticExtrudScrewWearIndex : REAL
VAR_INPUT
    rOutKgH       : REAL;  // 产量 [kg/h]
    rScrewRpm     : REAL;  // 螺杆转速 [r/min]
    rPowerKw      : REAL;  // 主机功率 [kW]
    rRefKgHPerRpm : REAL;  // 新机比产量 [(kg/h)/(r/min)]
    rRefKwhPerKg  : REAL;  // 新机比能耗 [kWh/kg]
    rWearLimit    : REAL;  // 报废阈值
END_VAR
VAR_OUTPUT
    bReplace      : BOOL;  // TRUE = 已达报废阈值
    rQDropPct     : REAL;  // 比产量跌幅 [%]
    rERisePct     : REAL;  // 比能耗涨幅 [%]
END_VAR
VAR CONSTANT
    DL_100   : REAL := 100.0;
    DL_ZERO  : REAL := 0.0001;
    DL_WQ    : REAL := 0.6;
    DL_WE    : REAL := 0.4;
END_VAR
VAR
    rQSpec : REAL;
    rESpec : REAL;
    rRaw   : REAL;
END_VAR

// 段 1｜预置
bReplace := FALSE;
rQDropPct := 0.0;
rERisePct := 0.0;
rQSpec := 0.0;
rESpec := 0.0;
rRaw := 0.0;

// 段 2｜比产量与比能耗（转速/产量为 0 时视为无效样本，指数不更新）
IF (rScrewRpm > DL_ZERO) AND (rOutKgH > DL_ZERO) AND (rRefKgHPerRpm > DL_ZERO) AND (rRefKwhPerKg > DL_ZERO) THEN
    rQSpec := rOutKgH / rScrewRpm;
    rESpec := rPowerKw / rOutKgH;
    rQDropPct := (1.0 - rQSpec / rRefKgHPerRpm) * DL_100;
    rERisePct := (rESpec / rRefKwhPerKg - 1.0) * DL_100;
    rRaw := DL_WQ * rQDropPct + DL_WE * rERisePct;
    IF rRaw < 0.0 THEN
        rRaw := 0.0;
    ELSIF rRaw > DL_100 THEN
        rRaw := DL_100;
    END_IF;
END_IF;

// 段 3｜报废判定
IF rRaw >= rWearLimit THEN
    bReplace := TRUE;
END_IF;

FC_DL_PlasticExtrudScrewWearIndex := rRaw;
END_FUNCTION
