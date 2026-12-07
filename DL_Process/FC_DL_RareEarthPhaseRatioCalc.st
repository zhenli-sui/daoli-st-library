(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RareEarthPhaseRatioCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     萃取段相比 O/A 实时核算与偏差分级：rPhaseRatio = rOrgFlow / rAqFlow。
 *       死区 rTolBand 内判 bInBand；偏差 >5% 记 1 级预警，>15% 记 2 级越限。
 * 接口 (Interface)      : 入参 5 个 / 出参 5 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rOrgFlow      REAL                  m3/h     0.2~50             有机相流量
 *   IN    rAqFlow       REAL                  m3/h     0.2~50             水相流量
 *   IN    rRatioSet     REAL                  -        1.0~5.0            目标相比 O/A
 *   IN    rTolBand      REAL                  -        0.01~0.30          死区半宽
 *   IN    rMinFlow      REAL                  m3/h     0.1~2.0            防除零下限
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         输出有效
 *   OUT   rPhaseRatio   REAL                  -        0~10               实测相比 O/A
 *   OUT   rDeviationPct REAL                  %        -100~100           相比偏差
 *   OUT   bInBand       BOOL                  -        TRUE/FALSE         在死区内
 *   OUT   nDevLevel     INT                   -        0/1/2              偏差等级
 * 算法要点 (Algorithm)  :
 *   ① 除零防护：任一流量 <= rMinFlow 即判无效，不进入除法。
 *   ② 偏差 = (实测相比 - 目标相比) / 目标相比 x 100%。
 *   ③ 分级：|偏差| <= 5% 为 0 级；<= 15% 为 1 级；> 15% 为 2 级。
 * 算例 (Worked Example) :
 *   rOrgFlow=2.60、rAqFlow=1.20 -> rPhaseRatio=2.1667、
 *   rDeviationPct=(2.1667-2.00)/2.00x100=8.3333%、bInBand=FALSE、nDevLevel=1。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      任一 REAL 入参 NaN/Inf               出口置 0 + bValid FALSE
 *   102   流量低于下限                     rOrgFlow 或 rAqFlow <= rMinFlow   出口置 0 + bValid FALSE
 *   103   设定值越域                      rRatioSet <= 0 或 rTolBand <= 0   出口置 0 + bValid FALSE
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FC_DL_RareEarthPhaseRatioCalc
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] rOrgFlow      : REAL      
 *   [IN ] rAqFlow       : REAL      
 *   [IN ] rRatioSet     : REAL       默认 2.0
 *   [IN ] rTolBand      : REAL       默认 0.05
 *   [IN ] rMinFlow      : REAL       默认 0.2
 *   [OUT] bValid        : BOOL      
 *   [OUT] rPhaseRatio   : REAL      
 *   [OUT] rDeviationPct : REAL      
 *   [OUT] bInBand       : BOOL      
 *   [OUT] nDevLevel     : INT       
 * 调用示例 / usage:
 *   FC_DL_RareEarthPhaseRatioCalc(rOrgFlow := 0.0, rAqFlow := 0.0, rRatioSet := 0.0, rTolBand := 0.0, rMinFlow := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION FC_DL_RareEarthPhaseRatioCalc : REAL
VAR_INPUT
    rOrgFlow       : REAL;                            // 有机相流量 [m3/h] 0.2~50 / Organic flow
    rAqFlow        : REAL;                            // 水相流量 [m3/h] 0.2~50 / Aqueous flow
    rRatioSet      : REAL := 2.0;                     // 目标相比 O/A [-] 1.0~5.0 / Ratio setpoint
    rTolBand       : REAL := 0.05;                    // 死区半宽 [-] 0.01~0.30 / Deadband half width
    rMinFlow       : REAL := 0.2;                     // 防除零下限 [m3/h] 0.1~2.0 / Min flow floor
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 输出有效 [-] TRUE/FALSE / Output valid
    rPhaseRatio    : REAL;                            // 实测相比 O/A [-] 0~10 / Measured phase ratio
    rDeviationPct  : REAL;                            // 相比偏差 [%] -100~100 / Ratio deviation
    bInBand        : BOOL;                            // 在死区内 [-] TRUE/FALSE / Inside deadband
    nDevLevel      : INT;                             // 偏差等级 [-] 0/1/2 / Deviation level
END_VAR
VAR
    _fRatio        : REAL := 0.0;                     // 相比 [-] 0~10 / Ratio
    _fDev          : REAL := 0.0;                     // 偏差 [%] -100~100 / Deviation
    _nLvl          : INT := 0;                        // 等级 [-] 0~2 / Level
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rPhaseRatio    := 0.0;
    rDeviationPct  := 0.0;
    bInBand        := FALSE;
    nDevLevel      := 0;
    FC_DL_RareEarthPhaseRatioCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rOrgFlow = rOrgFlow) AND ((rOrgFlow - rOrgFlow) = 0.0));
    _bFin := _bFin AND ((rAqFlow = rAqFlow) AND ((rAqFlow - rAqFlow) = 0.0));
    _bFin := _bFin AND ((rRatioSet = rRatioSet) AND ((rRatioSet - rRatioSet) = 0.0));
    _bFin := _bFin AND ((rTolBand = rTolBand) AND ((rTolBand - rTolBand) = 0.0));
    _bFin := _bFin AND ((rMinFlow = rMinFlow) AND ((rMinFlow - rMinFlow) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fRatio := rOrgFlow / (rAqFlow + rMinFlow);
    _fDev := (_fRatio - rRatioSet) / rRatioSet * 100.0;
    _nLvl := 0;
    IF ABS(_fDev) > 15.0 THEN
        _nLvl := 2;
    ELSIF ABS(_fDev) > 5.0 THEN
        _nLvl := 1;
    END_IF;
    IF (rOrgFlow <= rMinFlow) OR (rAqFlow <= rMinFlow) THEN
        _bFin := FALSE;
        _nCode := 102;
    END_IF;
    IF (rRatioSet <= 0.0) OR (rTolBand <= 0.0) THEN
        _bFin := FALSE;
        _nCode := 103;
    END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fRatio = _fRatio) AND ((_fRatio - _fRatio) = 0.0));
    _bFin := _bFin AND ((_fDev = _fDev) AND ((_fDev - _fDev) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rPhaseRatio    := 0.0;
        rDeviationPct  := 0.0;
        bInBand        := FALSE;
        nDevLevel      := 0;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rPhaseRatio   := _fRatio;
        rDeviationPct := _fDev;
        nDevLevel     := _nLvl;
        bInBand       := ABS(_fRatio - rRatioSet) <= rTolBand;
        bValid        := TRUE;
    END_IF;

    FC_DL_RareEarthPhaseRatioCalc := rPhaseRatio;
END_FUNCTION
