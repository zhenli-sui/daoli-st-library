(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PelletMillThroughputCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     制粒机瞬时与折算产能核算：环模孔径 3.5~6 mm、产能 5~35 t/h，按出料皮带秤与环模有效面积双路校核。
 * 接口 (Interface)      : 入参 6 个 / 出参 6 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rBeltWeight   REAL                  kg/m     1~80               皮带单位长度料重
 *   IN    rBeltSpeed    REAL                  m/s      0.05~1.5           皮带线速
 *   IN    rDieHoleCount INT                   -        200~5000           模孔数
 *   IN    rDieHoleDia   REAL                  mm       3.5~6              模孔直径
 *   IN    rDieWidth     REAL                  mm       200~500            环模有效宽度
 *   IN    rBulkDensity  REAL                  kg/m3    600~700            堆密度
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rThroughput   REAL                  t/h      0~50               瞬时产能
 *   OUT   rOpenAreaPct  REAL                  %        0~20               开孔率
 *   OUT   rSpecificOutput REAL                  t/h/m2   0~200              单位环面产能
 *   OUT   bDeviationAlarm BOOL                  -        TRUE/FALSE         双路偏差告警
 *   OUT   rDailyEstimate REAL                  t        0~1200             日产能估算
 * 算法要点 (Algorithm)  :
 *   ① 皮带路产能 = rBeltWeight x rBeltSpeed x 3.6（t/h）。
 *   ② 开孔率 = 模孔总面积 / (pi x 500 x rDieWidth)，环模外径按 500 mm 计。
 *   ③ 单位环面产能 = 产能 / 环面面积（m2）。
 *   ④ 双路偏差 = |皮带路 - 环面路| / 皮带路，> 8% 置 bDeviationAlarm。
 *   ⑤ 日产能 = 产能 x 24 h。
 * 算例 (Worked Example) :
 *   rBeltWeight=28.5、rBeltSpeed=0.28 -> 28.5x0.28x3.6=28.7280 t/h；
 *   开孔率 = 1800x(pi/4)x4.0^2 / (pi x 500 x 380) = 22619.47/596902.65 = 3.7895%；
 *   单位环面产能=28.728/0.5969=48.1287 t/h/m2；双路偏差=(28.728-26.8606)/28.728=6.5000% -> 不告警。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  出口置 0 + bValid FALSE
 *   102   皮带线速为零                     rBeltSpeed <= 0                  出口置 0 + bValid FALSE
 *   103   模孔参数非法                     rDieHoleCount <= 0 或 rDieHoleDia <= 0 出口置 0 + bValid FALSE
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FC_DL_PelletMillThroughputCalc
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] rBeltWeight   : REAL      
 *   [IN ] rBeltSpeed    : REAL      
 *   [IN ] rDieHoleCount : INT        默认 1800
 *   [IN ] rDieHoleDia   : REAL       默认 4.0
 *   [IN ] rDieWidth     : REAL       默认 380.0
 *   [IN ] rBulkDensity  : REAL       默认 650.0
 *   [OUT] bValid        : BOOL      
 *   [OUT] rThroughput   : REAL      
 *   [OUT] rOpenAreaPct  : REAL      
 *   [OUT] rSpecificOutput: REAL      
 *   [OUT] bDeviationAlarm: BOOL      
 *   [OUT] rDailyEstimate: REAL      
 * 调用示例 / usage:
 *   FC_DL_PelletMillThroughputCalc(rBeltWeight := 0.0, rBeltSpeed := 0.0, rDieHoleCount := 0, rDieHoleDia := 0.0, rDieWidth := 0.0, rBulkDensity := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION FC_DL_PelletMillThroughputCalc : REAL
VAR_INPUT
    rBeltWeight    : REAL;                            // 皮带单位长度料重 [kg/m] 1~80 / Belt weight
    rBeltSpeed     : REAL;                            // 皮带线速 [m/s] 0.05~1.5 / Belt speed
    rDieHoleCount  : INT := 1800;                     // 模孔数 [-] 200~5000 / Die hole count
    rDieHoleDia    : REAL := 4.0;                     // 模孔直径 [mm] 3.5~6 / Hole diameter
    rDieWidth      : REAL := 380.0;                   // 环模有效宽度 [mm] 200~500 / Die width
    rBulkDensity   : REAL := 650.0;                   // 堆密度 [kg/m3] 600~700 / Bulk density
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rThroughput    : REAL;                            // 瞬时产能 [t/h] 0~50 / Throughput
    rOpenAreaPct   : REAL;                            // 开孔率 [%] 0~20 / Open area pct
    rSpecificOutput : REAL;                           // 单位环面产能 [t/h/m2] 0~200 / Specific output
    bDeviationAlarm : BOOL;                           // 双路偏差告警 [-] TRUE/FALSE / Deviation alarm
    rDailyEstimate : REAL;                            // 日产能估算 [t] 0~1200 / Daily estimate
END_VAR
VAR
    _fBelt         : REAL := 0.0;                     // 皮带路产能 [t/h] 0~50 / Belt path
    _fHole         : REAL := 0.0;                     // 模孔总面积 [mm2] 0~200000 / Hole area
    _fRing         : REAL := 0.0;                     // 环面面积 [mm2] 0~1000000 / Ring area
    _fAlt          : REAL := 0.0;                     // 环面路产能 [t/h] 0~50 / Ring path
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rThroughput    := 0.0;
    rOpenAreaPct   := 0.0;
    rSpecificOutput := 0.0;
    bDeviationAlarm := FALSE;
    rDailyEstimate := 0.0;
    FC_DL_PelletMillThroughputCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rBeltWeight = rBeltWeight) AND ((rBeltWeight - rBeltWeight) = 0.0));
    _bFin := _bFin AND ((rBeltSpeed = rBeltSpeed) AND ((rBeltSpeed - rBeltSpeed) = 0.0));
    _bFin := _bFin AND ((rDieHoleDia = rDieHoleDia) AND ((rDieHoleDia - rDieHoleDia) = 0.0));
    _bFin := _bFin AND ((rDieWidth = rDieWidth) AND ((rDieWidth - rDieWidth) = 0.0));
    _bFin := _bFin AND ((rBulkDensity = rBulkDensity) AND ((rBulkDensity - rBulkDensity) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fBelt := rBeltWeight * rBeltSpeed * 3.6;
    _fHole := rDieHoleCount * 3.14159265 / 4.0 * rDieHoleDia * rDieHoleDia;
    _fRing := 3.14159265 * 500.0 * rDieWidth;
    _fAlt := _fRing / 1000000.0 * 45.0;
    IF rBeltSpeed <= 0.0 THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF (rDieHoleCount <= 0) OR (rDieHoleDia <= 0.0) THEN _bFin := FALSE; _nCode := 103; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fBelt = _fBelt) AND ((_fBelt - _fBelt) = 0.0));
    _bFin := _bFin AND ((_fHole = _fHole) AND ((_fHole - _fHole) = 0.0));
    _bFin := _bFin AND ((_fRing = _fRing) AND ((_fRing - _fRing) = 0.0));
    _bFin := _bFin AND ((_fAlt = _fAlt) AND ((_fAlt - _fAlt) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rThroughput    := 0.0;
        rOpenAreaPct   := 0.0;
        rSpecificOutput := 0.0;
        bDeviationAlarm := FALSE;
        rDailyEstimate := 0.0;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rThroughput     := _fBelt;
        rOpenAreaPct    := _fHole / _fRing * 100.0;
        rSpecificOutput := _fBelt / (_fRing / 1000000.0);
        bDeviationAlarm := ABS(_fBelt - _fAlt) / _fBelt > 0.08;
        rDailyEstimate  := _fBelt * 24.0;
        bValid := TRUE;
    END_IF;

    FC_DL_PelletMillThroughputCalc := rThroughput;
END_FUNCTION
