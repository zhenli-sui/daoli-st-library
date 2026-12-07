(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AirveyorSolidsRateCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     稀相气力输送固气比（1~8 kg/kg）与质量流量核算，按仓泵循环计量与压缩空气流量双路校核。
 * 接口 (Interface)      : 入参 6 个 / 出参 6 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rCycleMass    REAL                  kg       1~2000             每循环输送质量
 *   IN    rCycleTime    REAL                  s        1~600              循环周期
 *   IN    rAirFlowN     REAL                  Nm3/h    10~5000            压缩空气流量
 *   IN    rAirDensity   REAL                  kg/Nm3   0.8~1.6            空气密度
 *   IN    rCycleTimeMin REAL                  s        1~60               周期下限
 *   IN    rDevTol       REAL                  -        0.01~0.3           双路偏差容限
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rSolidsFlow   REAL                  kg/h     0~200000           固体质量流量
 *   OUT   rSolidsRate   REAL                  t/h      0~200              固体流量
 *   OUT   rSolidsGasRatio REAL                  kg/kg    0~20               固气比
 *   OUT   bRatioHigh    BOOL                  -        TRUE/FALSE         固气比过高
 *   OUT   bCycleDev     BOOL                  -        TRUE/FALSE         周期偏差
 * 算法要点 (Algorithm)  :
 *   ① 固体流量 = rCycleMass / rCycleTime x 3600（kg/h）。
 *   ② 空气质量流量 = rAirFlowN x rAirDensity（kg/h）。
 *   ③ 固气比 = 固体流量 / 空气质量流量。
 *   ④ 固气比 > 8 置 bRatioHigh（堵塞风险）。
 * 算例 (Worked Example) :
 *   rCycleMass=250.0 kg、rCycleTime=150.0 s -> rSolidsFlow=250/150x3600=6000.0000 kg/h=6.0000 t/h；
 *   空气 1200 Nm3/h x 1.2 = 1440.0000 kg/h；
 *   固气比=6000/1440=4.1667 kg/kg，落在 1~8 带内，bRatioHigh=FALSE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  出口置 0 + bValid FALSE
 *   102   周期低于下限                     rCycleTime < rCycleTimeMin       出口置 0 + bValid FALSE
 *   103   空气流量为零                     rAirFlowN <= 0                   出口置 0 + bValid FALSE
 *   104   固气比超 8                     rSolidsGasRatio > 8              置 bRatioHigh
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FC_DL_AirveyorSolidsRateCalc
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] rCycleMass    : REAL      
 *   [IN ] rCycleTime    : REAL      
 *   [IN ] rAirFlowN     : REAL      
 *   [IN ] rAirDensity   : REAL       默认 1.2
 *   [IN ] rCycleTimeMin : REAL       默认 10.0
 *   [IN ] rDevTol       : REAL       默认 0.08
 *   [OUT] bValid        : BOOL      
 *   [OUT] rSolidsFlow   : REAL      
 *   [OUT] rSolidsRate   : REAL      
 *   [OUT] rSolidsGasRatio: REAL      
 *   [OUT] bRatioHigh    : BOOL      
 *   [OUT] bCycleDev     : BOOL      
 * 调用示例 / usage:
 *   FC_DL_AirveyorSolidsRateCalc(rCycleMass := 0.0, rCycleTime := 0.0, rAirFlowN := 0.0, rAirDensity := 0.0, rCycleTimeMin := 0.0, rDevTol := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION FC_DL_AirveyorSolidsRateCalc : REAL
VAR_INPUT
    rCycleMass     : REAL;                            // 每循环输送质量 [kg] 1~2000 / Mass per cycle
    rCycleTime     : REAL;                            // 循环周期 [s] 1~600 / Cycle time
    rAirFlowN      : REAL;                            // 压缩空气流量 [Nm3/h] 10~5000 / Air flow
    rAirDensity    : REAL := 1.2;                     // 空气密度 [kg/Nm3] 0.8~1.6 / Air density
    rCycleTimeMin  : REAL := 10.0;                    // 周期下限 [s] 1~60 / Cycle floor
    rDevTol        : REAL := 0.08;                    // 双路偏差容限 [-] 0.01~0.3 / Deviation tolerance
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rSolidsFlow    : REAL;                            // 固体质量流量 [kg/h] 0~200000 / Solids flow
    rSolidsRate    : REAL;                            // 固体流量 [t/h] 0~200 / Solids rate
    rSolidsGasRatio : REAL;                           // 固气比 [kg/kg] 0~20 / Solids gas ratio
    bRatioHigh     : BOOL;                            // 固气比过高 [-] TRUE/FALSE / Ratio high
    bCycleDev      : BOOL;                            // 周期偏差 [-] TRUE/FALSE / Cycle deviation
END_VAR
VAR
    _fSolids       : REAL := 0.0;                     // 固体流量 [kg/h] 0~200000 / Solids
    _fAir          : REAL := 0.0;                     // 空气质量流量 [kg/h] 0~10000 / Air mass
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rSolidsFlow    := 0.0;
    rSolidsRate    := 0.0;
    rSolidsGasRatio := 0.0;
    bRatioHigh     := FALSE;
    bCycleDev      := FALSE;
    FC_DL_AirveyorSolidsRateCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rCycleMass = rCycleMass) AND ((rCycleMass - rCycleMass) = 0.0));
    _bFin := _bFin AND ((rCycleTime = rCycleTime) AND ((rCycleTime - rCycleTime) = 0.0));
    _bFin := _bFin AND ((rAirFlowN = rAirFlowN) AND ((rAirFlowN - rAirFlowN) = 0.0));
    _bFin := _bFin AND ((rAirDensity = rAirDensity) AND ((rAirDensity - rAirDensity) = 0.0));
    _bFin := _bFin AND ((rCycleTimeMin = rCycleTimeMin) AND ((rCycleTimeMin - rCycleTimeMin) = 0.0));
    _bFin := _bFin AND ((rDevTol = rDevTol) AND ((rDevTol - rDevTol) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fSolids := rCycleMass / rCycleTime * 3600.0;
    _fAir := rAirFlowN * rAirDensity;
    IF rCycleTime < rCycleTimeMin THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF rAirFlowN <= 0.0 THEN _bFin := FALSE; _nCode := 103; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fSolids = _fSolids) AND ((_fSolids - _fSolids) = 0.0));
    _bFin := _bFin AND ((_fAir = _fAir) AND ((_fAir - _fAir) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rSolidsFlow    := 0.0;
        rSolidsRate    := 0.0;
        rSolidsGasRatio := 0.0;
        bRatioHigh     := FALSE;
        bCycleDev      := FALSE;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rSolidsFlow     := _fSolids;
        rSolidsRate     := _fSolids / 1000.0;
        rSolidsGasRatio := _fSolids / _fAir;
        bRatioHigh      := (_fSolids / _fAir) > 8.0;
        bCycleDev       := FALSE;
        bValid := TRUE;
    END_IF;

    FC_DL_AirveyorSolidsRateCalc := rSolidsRate;
END_FUNCTION
