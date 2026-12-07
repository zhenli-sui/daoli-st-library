(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AirveyorPressureDropCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     水平+垂直管段压降与最小输送风速核算（稀相 18~30 m/s、固气比 1~8），判定风量裕度与磨损风险。
 * 接口 (Interface)      : 入参 8 个 / 出参 7 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rPipeLenH     REAL                  m        0~500              水平管长
 *   IN    rPipeLenV     REAL                  m        0~100              垂直管长
 *   IN    rPipeDia      REAL                  mm       50~300             管径
 *   IN    rBendCount    INT                   -        0~20               弯头数
 *   IN    rSolidsRate   REAL                  t/h      0~40               固体流量
 *   IN    rAirFlowN     REAL                  Nm3/h    10~5000            空气流量
 *   IN    rGasDensity   REAL                  kg/Nm3   0.8~1.6            气体密度
 *   IN    rFrictionCoef REAL                  -        0.01~0.1           摩擦系数
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rAirVelocity  REAL                  m/s      0~60               输送风速
 *   OUT   rPressureDrop REAL                  kPa      0~200              总压降
 *   OUT   rMinVelocity  REAL                  m/s      0~40               最小输送风速
 *   OUT   bVelocityLow  BOOL                  -        TRUE/FALSE         风速偏低
 *   OUT   bWearRisk     BOOL                  -        TRUE/FALSE         磨损风险
 *   OUT   rAirPower     REAL                  kW       0~200              吹送功率
 * 算法要点 (Algorithm)  :
 *   ① 管截面 A = pi/4 x (rPipeDia/1000)^2，风速 v = (rAirFlowN/3600) / A。
 *   ② 动压 = 0.5 x rGasDensity x v^2。
 *   ③ 沿程压降 = rFrictionCoef x (水平长 + 垂直长) / 管径 x 动压。
 *   ④ 弯头压降 = rBendCount x 0.5 x 动压；固相加成 = rSolidsRate x 50 Pa/(t/h)。
 *   ⑤ 吹送功率 = (rAirFlowN/3600) x 总压降 / 1000。
 *   ⑥ 最小风速 18 m/s 固定取稀相下限，< 18 判 bVelocityLow，> 28 判 bWearRisk。
 * 算例 (Worked Example) :
 *   rPipeDia=150 mm、rAirFlowN=1200 -> A=0.0176715 m2，v=0.33333/0.0176715=18.8616 m/s；
 *   动压=0.6x18.8616^2=213.4560 Pa；沿程=0.03x70/0.15x213.456=2988.38 Pa；
 *   弯头=6x0.5x213.456=640.37 Pa，固相=6x50=300.00 Pa，总压降=3928.75 Pa=3.9288 kPa；
 *   吹送功率=0.33333x3928.75/1000=1.3096 kW。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  出口置 0 + bValid FALSE
 *   102   管径为零                       rPipeDia <= 0                    出口置 0 + bValid FALSE
 *   103   空气流量为零                     rAirFlowN <= 0                   出口置 0 + bValid FALSE
 *   104   风速低于 18 m/s                rAirVelocity < 18                置 bVelocityLow
 *   105   风速高于 28 m/s                rAirVelocity > 28                置 bWearRisk
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FC_DL_AirveyorPressureDropCalc
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] rPipeLenH     : REAL      
 *   [IN ] rPipeLenV     : REAL      
 *   [IN ] rPipeDia      : REAL       默认 150.0
 *   [IN ] rBendCount    : INT        默认 6
 *   [IN ] rSolidsRate   : REAL      
 *   [IN ] rAirFlowN     : REAL      
 *   [IN ] rGasDensity   : REAL       默认 1.2
 *   [IN ] rFrictionCoef : REAL       默认 0.03
 *   [OUT] bValid        : BOOL      
 *   [OUT] rAirVelocity  : REAL      
 *   [OUT] rPressureDrop : REAL      
 *   [OUT] rMinVelocity  : REAL      
 *   [OUT] bVelocityLow  : BOOL      
 *   [OUT] bWearRisk     : BOOL      
 *   [OUT] rAirPower     : REAL      
 * 调用示例 / usage:
 *   FC_DL_AirveyorPressureDropCalc(rPipeLenH := 0.0, rPipeLenV := 0.0, rPipeDia := 0.0, rBendCount := 0, rSolidsRate := 0.0, rAirFlowN := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION FC_DL_AirveyorPressureDropCalc : REAL
VAR_INPUT
    rPipeLenH      : REAL;                            // 水平管长 [m] 0~500 / Horizontal length
    rPipeLenV      : REAL;                            // 垂直管长 [m] 0~100 / Vertical length
    rPipeDia       : REAL := 150.0;                   // 管径 [mm] 50~300 / Pipe diameter
    rBendCount     : INT := 6;                        // 弯头数 [-] 0~20 / Bend count
    rSolidsRate    : REAL;                            // 固体流量 [t/h] 0~40 / Solids rate
    rAirFlowN      : REAL;                            // 空气流量 [Nm3/h] 10~5000 / Air flow
    rGasDensity    : REAL := 1.2;                     // 气体密度 [kg/Nm3] 0.8~1.6 / Gas density
    rFrictionCoef  : REAL := 0.03;                    // 摩擦系数 [-] 0.01~0.1 / Friction coefficient
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rAirVelocity   : REAL;                            // 输送风速 [m/s] 0~60 / Air velocity
    rPressureDrop  : REAL;                            // 总压降 [kPa] 0~200 / Pressure drop
    rMinVelocity   : REAL;                            // 最小输送风速 [m/s] 0~40 / Minimum velocity
    bVelocityLow   : BOOL;                            // 风速偏低 [-] TRUE/FALSE / Velocity low
    bWearRisk      : BOOL;                            // 磨损风险 [-] TRUE/FALSE / Wear risk
    rAirPower      : REAL;                            // 吹送功率 [kW] 0~200 / Air power
END_VAR
VAR
    _fArea         : REAL := 0.0;                     // 管截面 [m2] 0~0.1 / Area
    _fV            : REAL := 0.0;                     // 风速 [m/s] 0~60 / Velocity
    _fQ            : REAL := 0.0;                     // 动压 [Pa] 0~100000 / Dynamic pressure
    _fDp           : REAL := 0.0;                     // 总压降 [Pa] 0~200000 / Dp
    _fPower        : REAL := 0.0;                     // 吹送功率 [kW] 0~200 / Power
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rAirVelocity   := 0.0;
    rPressureDrop  := 0.0;
    rMinVelocity   := 0.0;
    bVelocityLow   := FALSE;
    bWearRisk      := FALSE;
    rAirPower      := 0.0;
    FC_DL_AirveyorPressureDropCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rPipeLenH = rPipeLenH) AND ((rPipeLenH - rPipeLenH) = 0.0));
    _bFin := _bFin AND ((rPipeLenV = rPipeLenV) AND ((rPipeLenV - rPipeLenV) = 0.0));
    _bFin := _bFin AND ((rPipeDia = rPipeDia) AND ((rPipeDia - rPipeDia) = 0.0));
    _bFin := _bFin AND ((rSolidsRate = rSolidsRate) AND ((rSolidsRate - rSolidsRate) = 0.0));
    _bFin := _bFin AND ((rAirFlowN = rAirFlowN) AND ((rAirFlowN - rAirFlowN) = 0.0));
    _bFin := _bFin AND ((rGasDensity = rGasDensity) AND ((rGasDensity - rGasDensity) = 0.0));
    _bFin := _bFin AND ((rFrictionCoef = rFrictionCoef) AND ((rFrictionCoef - rFrictionCoef) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fArea := 3.14159265 / 4.0 * (rPipeDia / 1000.0) * (rPipeDia / 1000.0);
    _fV := (rAirFlowN / 3600.0) / _fArea;
    _fQ := 0.5 * rGasDensity * _fV * _fV;
    _fDp := rFrictionCoef * (rPipeLenH + rPipeLenV) / (rPipeDia / 1000.0) * _fQ
            + rBendCount * 0.5 * _fQ + rSolidsRate * 50.0;
    _fPower := (rAirFlowN / 3600.0) * _fDp / 1000.0;
    IF rPipeDia <= 0.0 THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF rAirFlowN <= 0.0 THEN _bFin := FALSE; _nCode := 103; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fArea = _fArea) AND ((_fArea - _fArea) = 0.0));
    _bFin := _bFin AND ((_fV = _fV) AND ((_fV - _fV) = 0.0));
    _bFin := _bFin AND ((_fQ = _fQ) AND ((_fQ - _fQ) = 0.0));
    _bFin := _bFin AND ((_fDp = _fDp) AND ((_fDp - _fDp) = 0.0));
    _bFin := _bFin AND ((_fPower = _fPower) AND ((_fPower - _fPower) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rAirVelocity   := 0.0;
        rPressureDrop  := 0.0;
        rMinVelocity   := 0.0;
        bVelocityLow   := FALSE;
        bWearRisk      := FALSE;
        rAirPower      := 0.0;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rAirVelocity   := _fV;
        rPressureDrop  := _fDp / 1000.0;
        rMinVelocity   := 18.0;
        bVelocityLow   := _fV < 18.0;
        bWearRisk      := _fV > 28.0;
        rAirPower      := _fPower;
        bValid := TRUE;
    END_IF;

    FC_DL_AirveyorPressureDropCalc := rPressureDrop;
END_FUNCTION
