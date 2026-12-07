(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PelletMillPowerLoadCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     吨电耗（8~22 kWh/t）与主电机负载率核算，用于判定模孔堵塞与喂料过量两种典型工况。
 * 接口 (Interface)      : 入参 6 个 / 出参 6 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rVoltage      REAL                  V        300~450            线电压
 *   IN    rCurrent      REAL                  A        0~600              线电流
 *   IN    rPowerFactor  REAL                  -        0.7~1.0            功率因数
 *   IN    rThroughput   REAL                  t/h      0~40               产能
 *   IN    rRatedPower   REAL                  kW       50~400             额定功率
 *   IN    rThroughputMin REAL                  t/h      0.1~2              产能下限
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rActivePower  REAL                  kW       0~500              有功功率
 *   OUT   rLoadPct      REAL                  %        0~200              负载率
 *   OUT   rKwhPerTon    REAL                  kWh/t    0~50               吨电耗
 *   OUT   nDiagCode     INT                   -        0~3                工况诊断
 *   OUT   bDiagAlarm    BOOL                  -        TRUE/FALSE         诊断告警
 * 算法要点 (Algorithm)  :
 *   ① 有功功率 = 1.7320508 x rVoltage x rCurrent x rPowerFactor / 1000（kW）。
 *   ② 负载率 = 有功 / rRatedPower x 100%。
 *   ③ 吨电耗 = 有功 / rThroughput。
 *   ④ 诊断：负载 > 95% 判喂料过量；负载 < 50% 且吨电耗 > 18 判模孔堵塞；产能 < 1 t/h 且负载 < 30% 判空模。
 * 算例 (Worked Example) :
 *   rVoltage=380、rCurrent=120、rPowerFactor=0.87 -> 有功=1.7320508x380x120x0.87/1000=68.7140 kW；
 *   rThroughput=3.5 -> rKwhPerTon=68.7140/3.5=19.6326 kWh/t，负载率=42.9463%；
 *   负载 42.9463% < 50 且吨电耗 19.6326 > 18 -> nDiagCode=2（模孔堵塞）、bDiagAlarm=TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  出口置 0 + bValid FALSE
 *   102   产能低于下限                     rThroughput <= rThroughputMin    出口置 0 + bValid FALSE
 *   103   额定功率为零                     rRatedPower <= 0                 出口置 0 + bValid FALSE
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FC_DL_PelletMillPowerLoadCalc
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] rVoltage      : REAL      
 *   [IN ] rCurrent      : REAL      
 *   [IN ] rPowerFactor  : REAL       默认 0.87
 *   [IN ] rThroughput   : REAL      
 *   [IN ] rRatedPower   : REAL       默认 160.0
 *   [IN ] rThroughputMin: REAL       默认 0.5
 *   [OUT] bValid        : BOOL      
 *   [OUT] rActivePower  : REAL      
 *   [OUT] rLoadPct      : REAL      
 *   [OUT] rKwhPerTon    : REAL      
 *   [OUT] nDiagCode     : INT       
 *   [OUT] bDiagAlarm    : BOOL      
 * 调用示例 / usage:
 *   FC_DL_PelletMillPowerLoadCalc(rVoltage := 0.0, rCurrent := 0.0, rPowerFactor := 0.0, rThroughput := 0.0, rRatedPower := 0.0, rThroughputMin := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION FC_DL_PelletMillPowerLoadCalc : REAL
VAR_INPUT
    rVoltage       : REAL;                            // 线电压 [V] 300~450 / Line voltage
    rCurrent       : REAL;                            // 线电流 [A] 0~600 / Line current
    rPowerFactor   : REAL := 0.87;                    // 功率因数 [-] 0.7~1.0 / Power factor
    rThroughput    : REAL;                            // 产能 [t/h] 0~40 / Throughput
    rRatedPower    : REAL := 160.0;                   // 额定功率 [kW] 50~400 / Rated power
    rThroughputMin : REAL := 0.5;                     // 产能下限 [t/h] 0.1~2 / Throughput floor
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rActivePower   : REAL;                            // 有功功率 [kW] 0~500 / Active power
    rLoadPct       : REAL;                            // 负载率 [%] 0~200 / Load pct
    rKwhPerTon     : REAL;                            // 吨电耗 [kWh/t] 0~50 / kWh per ton
    nDiagCode      : INT;                             // 工况诊断 [-] 0~3 / Diagnosis
    bDiagAlarm     : BOOL;                            // 诊断告警 [-] TRUE/FALSE / Diag alarm
END_VAR
VAR
    _fP            : REAL := 0.0;                     // 有功功率 [kW] 0~500 / Active power
    _fLoad         : REAL := 0.0;                     // 负载率 [%] 0~200 / Load pct
    _fKwh          : REAL := 0.0;                     // 吨电耗 [kWh/t] 0~50 / kWh/t
    _nDiag         : INT := 0;                        // 诊断码 [-] 0~3 / Diag
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rActivePower   := 0.0;
    rLoadPct       := 0.0;
    rKwhPerTon     := 0.0;
    nDiagCode      := 0;
    bDiagAlarm     := FALSE;
    FC_DL_PelletMillPowerLoadCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rVoltage = rVoltage) AND ((rVoltage - rVoltage) = 0.0));
    _bFin := _bFin AND ((rCurrent = rCurrent) AND ((rCurrent - rCurrent) = 0.0));
    _bFin := _bFin AND ((rPowerFactor = rPowerFactor) AND ((rPowerFactor - rPowerFactor) = 0.0));
    _bFin := _bFin AND ((rThroughput = rThroughput) AND ((rThroughput - rThroughput) = 0.0));
    _bFin := _bFin AND ((rRatedPower = rRatedPower) AND ((rRatedPower - rRatedPower) = 0.0));
    _bFin := _bFin AND ((rThroughputMin = rThroughputMin) AND ((rThroughputMin - rThroughputMin) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fP := 1.7320508 * rVoltage * rCurrent * rPowerFactor / 1000.0;
    _fLoad := _fP / rRatedPower * 100.0;
    _fKwh := _fP / rThroughput;
    _nDiag := 0;
    IF _fLoad > 95.0 THEN
        _nDiag := 1;
    ELSIF (_fLoad < 50.0) AND (_fKwh > 18.0) THEN
        _nDiag := 2;
    ELSIF (rThroughput < 1.0) AND (_fLoad < 30.0) THEN
        _nDiag := 3;
    END_IF;
    IF rThroughput <= rThroughputMin THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF rRatedPower <= 0.0 THEN _bFin := FALSE; _nCode := 103; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fP = _fP) AND ((_fP - _fP) = 0.0));
    _bFin := _bFin AND ((_fLoad = _fLoad) AND ((_fLoad - _fLoad) = 0.0));
    _bFin := _bFin AND ((_fKwh = _fKwh) AND ((_fKwh - _fKwh) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rActivePower   := 0.0;
        rLoadPct       := 0.0;
        rKwhPerTon     := 0.0;
        nDiagCode      := 0;
        bDiagAlarm     := FALSE;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rActivePower := _fP;
        rLoadPct := _fLoad;
        rKwhPerTon := _fKwh;
        nDiagCode := _nDiag;
        bDiagAlarm := _nDiag <> 0;
        bValid := TRUE;
    END_IF;

    FC_DL_PelletMillPowerLoadCalc := rKwhPerTon;
END_FUNCTION
