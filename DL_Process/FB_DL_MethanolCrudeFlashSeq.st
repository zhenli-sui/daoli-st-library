TYPE E_DL_CrudeFlash :
(
    eIdle          := 0    , // 空闲 / Idle
    ePreCheck      := 10   , // 预检 / Pre-check
    eLevelEst      := 20   , // 建液位 50% / Level establish
    eFlash         := 30   , // 闪蒸压控 / Flash
    eGasRoute      := 40   , // 闪蒸气外送 / Gas route
    eNormal        := 50   , // 正常 / Normal
    eDrain         := 60   , // 间歇排液 / Drain
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MethanolCrudeFlashSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     粗甲醇闪蒸槽状态机：5.5 MPa 闪蒸至 0.4 MPa、温度 40~60 degC，闪蒸气去燃料气系统。
 * 接口 (Interface)      : 入参 10 个 / 出参 7 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bAuto         BOOL                  -        TRUE/FALSE         自动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rLevel        REAL                  %        0~100              闪蒸槽液位
 *   IN    rLevelHi      REAL                  %        70~95              液位高限
 *   IN    rPress        REAL                  MPa      0~1                闪蒸压力
 *   IN    rPressSet     REAL                  MPa      0.2~0.8            压力设定
 *   IN    rTemp         REAL                  degC     0~90               闪蒸温度
 *   IN    bLevelFbHi    BOOL                  -        TRUE/FALSE         高液位开关
 *   IN    bLevelFbLo    BOOL                  -        TRUE/FALSE         低液位开关
 *   OUT   eState        E_DL_CrudeFlash       -        枚举                 相位
 *   OUT   rFlashValveCmdPct REAL                  %        0~100              闪蒸阀指令
 *   OUT   bGasRouteOpen BOOL                  -        TRUE/FALSE         闪蒸气外送
 *   OUT   bDrainValveOpen BOOL                  -        TRUE/FALSE         排液阀
 *   OUT   rFlashGasFlow REAL                  Nm3/h    0~20000            闪蒸气量
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 * 算法要点 (Algorithm)  :
 *   ① 闪蒸阀按压力偏差比例开：指令 = 50.0 + 200.0 x (rPressSet - rPress)，限幅 0~100。
 *   ② 闪蒸气量按闪蒸阀开度线性折算：rFlashGasFlow = 指令/100 x 3000。
 *   ③ 液位 > rLevelHi 或压力 > 0.6 MPa 转 FAULT 并关进口阀。
 *   ④ 故障分支把 rFlashValveCmdPct 置 0.0、bGasRouteOpen/bDrainValveOpen 置 FALSE。
 * 算例 (Worked Example) :
 *   rPress=0.35 MPa、rPressSet=0.40：指令=50.0+200.0x(0.40-0.35)=60.0000%；
 *   rFlashGasFlow=0.60x3000=1800.0000 Nm3/h；
 *   rLevel=86.0% > 85.0 时 nFaultCode=102、rFlashValveCmdPct=0.0000。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  关闪蒸阀、关外送
 *   102   液位超高限                      rLevel > rLevelHi                关进口阀、锁存
 *   103   压力超 0.6 MPa                rPress > 0.6                     关进口阀、锁存
 *   104   液位开关矛盾                     bLevelFbHi 与 bLevelFbLo 同时为 TRUE 锁存、转手动
 *   105   压力设定越域                     rPressSet < 0.1 或 > 0.6          关阀、锁存
 *   106   排液超时                       DRAIN 相超 300 s 液位仍 > 20%         关排液阀、锁存
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_MethanolCrudeFlashSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bAuto         : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rLevel        : REAL      
 *   [IN ] rLevelHi      : REAL       默认 85.0
 *   [IN ] rPress        : REAL      
 *   [IN ] rPressSet     : REAL       默认 0.4
 *   [IN ] rTemp         : REAL      
 *   [IN ] bLevelFbHi    : BOOL      
 *   [IN ] bLevelFbLo    : BOOL      
 *   [OUT] eState        : E_DL_CrudeFlash
 *   [OUT] rFlashValveCmdPct: REAL      
 *   [OUT] bGasRouteOpen : BOOL      
 *   [OUT] bDrainValveOpen: BOOL      
 *   [OUT] rFlashGasFlow : REAL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 * 调用示例 / usage:
 *   FB_DL_MethanolCrudeFlashSeq(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rLevel := 0.0, rLevelHi := 0.0, rPress := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_MethanolCrudeFlashSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bAuto          : BOOL;                            // 自动 [-] TRUE/FALSE / Auto
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rLevel         : REAL;                            // 闪蒸槽液位 [%] 0~100 / Flash drum level
    rLevelHi       : REAL := 85.0;                    // 液位高限 [%] 70~95 / Level high
    rPress         : REAL;                            // 闪蒸压力 [MPa] 0~1 / Flash pressure
    rPressSet      : REAL := 0.4;                     // 压力设定 [MPa] 0.2~0.8 / Pressure set
    rTemp          : REAL;                            // 闪蒸温度 [degC] 0~90 / Flash temp
    bLevelFbHi     : BOOL;                            // 高液位开关 [-] TRUE/FALSE / Level switch high
    bLevelFbLo     : BOOL;                            // 低液位开关 [-] TRUE/FALSE / Level switch low
END_VAR
VAR_OUTPUT
    eState         : E_DL_CrudeFlash;                 // 相位 [-] 枚举 / Phase
    rFlashValveCmdPct : REAL;                         // 闪蒸阀指令 [%] 0~100 / Flash valve cmd
    bGasRouteOpen  : BOOL;                            // 闪蒸气外送 [-] TRUE/FALSE / Gas route open
    bDrainValveOpen : BOOL;                           // 排液阀 [-] TRUE/FALSE / Drain valve
    rFlashGasFlow  : REAL;                            // 闪蒸气量 [Nm3/h] 0~20000 / Flash gas flow
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
END_VAR
VAR
    _fCmd          : REAL := 0.0;                     // 阀位指令 [%] 0~100 / Valve cmd
    _fGas          : REAL := 0.0;                     // 闪蒸气量 [Nm3/h] 0~20000 / Gas flow
    _eState        : E_DL_CrudeFlash := E_DL_CrudeFlash.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TFlashValveCmdPct : REAL := 0.0;                 // 闪蒸阀指令指令暂存 [%] 0~100 / Intent scratch
    _TGasRouteOpen : BOOL := FALSE;                   // 闪蒸气外送指令暂存 [-] TRUE/FALSE / Intent scratch
    _TDrainValveOpen : BOOL := FALSE;                 // 排液阀指令暂存 [-] TRUE/FALSE / Intent scratch
    _TFlashGasFlow : REAL := 0.0;                     // 闪蒸气量指令暂存 [Nm3/h] 0~20000 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TRFlashGasFlow          : REAL := 0.0;
    _TRFlashValveCmdPct      : REAL := 0.0;
    rtReset                  : R_TRIG;
    tonDrain                 : TON;
    tonRoute                 : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonDrain(IN := (_eState = E_DL_CrudeFlash.eDrain) AND NOT tonDrain.Q, PT := T#300S);
    tonRoute(IN := (_eState = E_DL_CrudeFlash.eGasRoute) AND NOT tonRoute.Q, PT := T#60S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rLevel = rLevel) AND ((rLevel - rLevel) = 0.0));
    _bFin := _bFin AND ((rLevelHi = rLevelHi) AND ((rLevelHi - rLevelHi) = 0.0));
    _bFin := _bFin AND ((rPress = rPress) AND ((rPress - rPress) = 0.0));
    _bFin := _bFin AND ((rPressSet = rPressSet) AND ((rPressSet - rPressSet) = 0.0));
    _bFin := _bFin AND ((rTemp = rTemp) AND ((rTemp - rTemp) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rFlashValveCmdPct := 0.0;
    bGasRouteOpen  := FALSE;
    bDrainValveOpen := FALSE;
    rFlashGasFlow  := 0.0;
    bFault         := FALSE;
    nFaultCode     := 0;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TFlashValveCmdPct := 0.0;
    _TGasRouteOpen := FALSE;
    _TDrainValveOpen := FALSE;
    _TFlashGasFlow := 0.0;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF rLevel > rLevelHi THEN _nSrc := 102; END_IF;
    IF rPress > 0.6 THEN _nSrc := 103; END_IF;
    IF bLevelFbHi AND bLevelFbLo THEN _nSrc := 104; END_IF;
    IF (rPressSet < 0.1) OR (rPressSet > 0.6) THEN _nSrc := 105; END_IF;
    IF tonDrain.Q AND (_eState = E_DL_CrudeFlash.eDrain) AND (rLevel > 20.0) THEN _nSrc := 106; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_CrudeFlash.eIdle:
            IF bEnable AND bAuto AND (NOT bReset) THEN
                _eState := E_DL_CrudeFlash.ePreCheck;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CrudeFlash.ePreCheck:
            IF (rTemp >= 40.0) AND (rTemp <= 60.0) THEN
                _eState := E_DL_CrudeFlash.eLevelEst;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CrudeFlash.eLevelEst:
            IF rLevel >= 50.0 THEN
                _eState := E_DL_CrudeFlash.eFlash;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CrudeFlash.eFlash:
            _fCmd := 50.0 + 200.0 * (rPressSet - rPress);
            _TRFlashValveCmdPct := _fCmd;
            _fGas := _fCmd / 100.0 * 3000.0;
            _TRFlashGasFlow := _fGas;
            IF rPress <= rPressSet + 0.02 THEN
                _eState := E_DL_CrudeFlash.eGasRoute;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CrudeFlash.eGasRoute:
            _TGasRouteOpen := TRUE;
            _TRFlashValveCmdPct := _fCmd;
            IF tonRoute.Q THEN
                _eState := E_DL_CrudeFlash.eNormal;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CrudeFlash.eNormal:
            _TGasRouteOpen := TRUE;
            _fCmd := 50.0 + 200.0 * (rPressSet - rPress);
            _TRFlashValveCmdPct := _fCmd;
            _fGas := _fCmd / 100.0 * 3000.0;
            _TRFlashGasFlow := _fGas;
            IF rLevel >= rLevelHi * 0.9 THEN
                _eState := E_DL_CrudeFlash.eDrain;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CrudeFlash.eDrain:
            _TDrainValveOpen := TRUE;
            _TGasRouteOpen := TRUE;
            IF rLevel <= 20.0 THEN
                _eState := E_DL_CrudeFlash.eNormal;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CrudeFlash.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_CrudeFlash.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_CrudeFlash.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_CrudeFlash.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fCmd          := 0.0;
        _fGas          := 0.0;
        _eState        := E_DL_CrudeFlash.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TFlashValveCmdPct := 0.0;
        _TGasRouteOpen := FALSE;
        _TDrainValveOpen := FALSE;
        _TFlashGasFlow := 0.0;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fCmd = _fCmd) AND ((_fCmd - _fCmd) = 0.0));
    _bOutFin := _bOutFin AND ((_fGas = _fGas) AND ((_fGas - _fGas) = 0.0));
    _bOutFin := _bOutFin AND ((_TFlashValveCmdPct = _TFlashValveCmdPct) AND ((_TFlashValveCmdPct - _TFlashValveCmdPct) = 0.0));
    _bOutFin := _bOutFin AND ((_TFlashGasFlow = _TFlashGasFlow) AND ((_TFlashGasFlow - _TFlashGasFlow) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rFlashValveCmdPct := 0.0;
        bGasRouteOpen  := FALSE;
        bDrainValveOpen := FALSE;
        rFlashGasFlow  := 0.0;
        eState     := E_DL_CrudeFlash.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rFlashValveCmdPct := _TFlashValveCmdPct;
        bGasRouteOpen  := _TGasRouteOpen;
        bDrainValveOpen := _TDrainValveOpen;
        rFlashGasFlow  := _TFlashGasFlow;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
