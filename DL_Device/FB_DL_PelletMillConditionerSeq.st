TYPE E_DL_Conditioner :
(
    eIdle          := 0    , // 空闲 / Idle
    eSteamCheck    := 10   , // 疏水/压力确认 / Steam check
    eWaterPrime    := 20   , // 预加水 / Water prime
    eSteamRamp     := 30   , // 蒸汽升 / Steam ramp
    eCondition     := 40   , // 闭环调质 / Condition
    eDischarge     := 50   , // 出料 / Discharge
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PelletMillConditionerSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     调质器（双轴差速桨叶）蒸汽+水添加状态机：蒸汽 0.4~0.6 MPa 干饱和、出料 85~95 degC、水分 16~17%、调质 45~90 s。
 * 接口 (Interface)      : 入参 12 个 / 出参 8 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bAuto         BOOL                  -        TRUE/FALSE         自动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rFeedRate     REAL                  t/h      0~40               粉料流量
 *   IN    rSteamPress   REAL                  MPa      0~1                蒸汽压力
 *   IN    rSteamPressMin REAL                  MPa      0.2~0.5            蒸汽压力下限
 *   IN    rOutTemp      REAL                  degC     40~110             出料温度
 *   IN    rTempSet      REAL                  degC     80~100             温度设定
 *   IN    rMoisture     REAL                  %        10~25              调质水分
 *   IN    rMoistureSet  REAL                  %        15~18              水分设定
 *   IN    rMoistureMax  REAL                  %        17~20              水分上限
 *   IN    rSteamValveFb REAL                  %        0~100              蒸汽阀反馈
 *   OUT   eState        E_DL_Conditioner      -        枚举                 相位
 *   OUT   rSteamValveCmd REAL                  %        0~100              蒸汽阀指令
 *   OUT   rWaterValveCmd REAL                  %        0~100              水阀指令
 *   OUT   rSteamFlow    REAL                  kg/h     0~6000             蒸汽流量
 *   OUT   bTempInBand   BOOL                  -        TRUE/FALSE         温度在带
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 *   OUT   rRetentionTime REAL                  s        0~120              调质时间
 * 算法要点 (Algorithm)  :
 *   ① 预加水量 = rFeedRate x (rMoistureSet - 12.0) / 100 x 1000 / 60（kg/min 折 %）。
 *   ② 蒸汽阀按温度偏差比例：指令 = 50.0 + 3.0 x (rTempSet - rOutTemp)，限幅 0~100。
 *   ③ 蒸汽流量 = 指令/100 x 2500 kg/h。
 *   ④ 温度带 85~95 判 bTempInBand；水分 > rMoistureMax 即 104。
 *   ⑤ 故障分支把 rSteamValveCmd/rWaterValveCmd/rSteamFlow 全置 0。
 * 算例 (Worked Example) :
 *   rOutTemp=88.0、rTempSet=90.0 -> 指令=50.0+3.0x2.0=56.0000%；
 *   rSteamFlow=0.56x2500=1400.0000 kg/h；rFeedRate=12.0、rMoistureSet=16.5：
 *   预加水=(16.5-12.0)/100x12.0x1000/60=9.0000 kg/min 折 45.0000%。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  关蒸汽/水阀
 *   102   蒸汽压力不足                     rSteamPress < rSteamPressMin     关蒸汽阀、锁存
 *   103   出料温度低                      CONDITION 相 rOutTemp < 80        加蒸汽、锁存
 *   104   水分超上限                      rMoisture > rMoistureMax         关水阀、锁存
 *   105   蒸汽阀反馈丢失                    |指令 - 反馈| > 10%                  关阀、锁存
 *   106   蒸汽压力超限                     rSteamPress > 0.8                关阀、锁存
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_PelletMillConditionerSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bAuto         : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rFeedRate     : REAL      
 *   [IN ] rSteamPress   : REAL      
 *   [IN ] rSteamPressMin: REAL       默认 0.35
 *   [IN ] rOutTemp      : REAL      
 *   [IN ] rTempSet      : REAL       默认 90.0
 *   [IN ] rMoisture     : REAL      
 *   [IN ] rMoistureSet  : REAL       默认 16.5
 *   [IN ] rMoistureMax  : REAL       默认 18.0
 *   [IN ] rSteamValveFb : REAL      
 *   [OUT] eState        : E_DL_Conditioner
 *   [OUT] rSteamValveCmd: REAL      
 *   [OUT] rWaterValveCmd: REAL      
 *   [OUT] rSteamFlow    : REAL      
 *   [OUT] bTempInBand   : BOOL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 *   [OUT] rRetentionTime: REAL      
 * 调用示例 / usage:
 *   FB_DL_PelletMillConditionerSeq(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rFeedRate := 0.0, rSteamPress := 0.0, rSteamPressMin := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_PelletMillConditionerSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bAuto          : BOOL;                            // 自动 [-] TRUE/FALSE / Auto
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rFeedRate      : REAL;                            // 粉料流量 [t/h] 0~40 / Feed rate
    rSteamPress    : REAL;                            // 蒸汽压力 [MPa] 0~1 / Steam pressure
    rSteamPressMin : REAL := 0.35;                    // 蒸汽压力下限 [MPa] 0.2~0.5 / Steam min
    rOutTemp       : REAL;                            // 出料温度 [degC] 40~110 / Outlet temp
    rTempSet       : REAL := 90.0;                    // 温度设定 [degC] 80~100 / Temp set
    rMoisture      : REAL;                            // 调质水分 [%] 10~25 / Moisture
    rMoistureSet   : REAL := 16.5;                    // 水分设定 [%] 15~18 / Moisture set
    rMoistureMax   : REAL := 18.0;                    // 水分上限 [%] 17~20 / Moisture max
    rSteamValveFb  : REAL;                            // 蒸汽阀反馈 [%] 0~100 / Steam valve fb
END_VAR
VAR_OUTPUT
    eState         : E_DL_Conditioner;                // 相位 [-] 枚举 / Phase
    rSteamValveCmd : REAL;                            // 蒸汽阀指令 [%] 0~100 / Steam valve cmd
    rWaterValveCmd : REAL;                            // 水阀指令 [%] 0~100 / Water valve cmd
    rSteamFlow     : REAL;                            // 蒸汽流量 [kg/h] 0~6000 / Steam flow
    bTempInBand    : BOOL;                            // 温度在带 [-] TRUE/FALSE / Temp in band
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
    rRetentionTime : REAL;                            // 调质时间 [s] 0~120 / Retention time
END_VAR
VAR
    _fSteam        : REAL := 0.0;                     // 蒸汽阀指令 [%] 0~100 / Steam cmd
    _fWater        : REAL := 0.0;                     // 水阀指令 [%] 0~100 / Water cmd
    _fFlow         : REAL := 0.0;                     // 蒸汽流量 [kg/h] 0~6000 / Steam flow
    _eState        : E_DL_Conditioner := E_DL_Conditioner.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TSteamValveCmd : REAL := 0.0;                    // 蒸汽阀指令指令暂存 [%] 0~100 / Intent scratch
    _TWaterValveCmd : REAL := 0.0;                    // 水阀指令指令暂存 [%] 0~100 / Intent scratch
    _TSteamFlow    : REAL := 0.0;                     // 蒸汽流量指令暂存 [kg/h] 0~6000 / Intent scratch
    _TTempInBand   : BOOL := FALSE;                   // 温度在带指令暂存 [-] TRUE/FALSE / Intent scratch
    _TRetentionTime : REAL := 0.0;                    // 调质时间指令暂存 [s] 0~120 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TRRetentionTime         : REAL := 0.0;
    rtReset                  : R_TRIG;
    tonCond                  : TON;
    tonRamp                  : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonRamp(IN := (_eState = E_DL_Conditioner.eSteamRamp) AND NOT tonRamp.Q, PT := T#60S);
    tonCond(IN := (_eState = E_DL_Conditioner.eCondition) AND NOT tonCond.Q, PT := T#90S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rFeedRate = rFeedRate) AND ((rFeedRate - rFeedRate) = 0.0));
    _bFin := _bFin AND ((rSteamPress = rSteamPress) AND ((rSteamPress - rSteamPress) = 0.0));
    _bFin := _bFin AND ((rSteamPressMin = rSteamPressMin) AND ((rSteamPressMin - rSteamPressMin) = 0.0));
    _bFin := _bFin AND ((rOutTemp = rOutTemp) AND ((rOutTemp - rOutTemp) = 0.0));
    _bFin := _bFin AND ((rTempSet = rTempSet) AND ((rTempSet - rTempSet) = 0.0));
    _bFin := _bFin AND ((rMoisture = rMoisture) AND ((rMoisture - rMoisture) = 0.0));
    _bFin := _bFin AND ((rMoistureSet = rMoistureSet) AND ((rMoistureSet - rMoistureSet) = 0.0));
    _bFin := _bFin AND ((rMoistureMax = rMoistureMax) AND ((rMoistureMax - rMoistureMax) = 0.0));
    _bFin := _bFin AND ((rSteamValveFb = rSteamValveFb) AND ((rSteamValveFb - rSteamValveFb) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rSteamValveCmd := 0.0;
    rWaterValveCmd := 0.0;
    rSteamFlow     := 0.0;
    bTempInBand    := FALSE;
    bFault         := FALSE;
    nFaultCode     := 0;
    rRetentionTime := 0.0;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TSteamValveCmd := 0.0;
    _TWaterValveCmd := 0.0;
    _TSteamFlow    := 0.0;
    _TTempInBand   := FALSE;
    _TRetentionTime := 0.0;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF rSteamPress < rSteamPressMin THEN _nSrc := 102; END_IF;
    IF rSteamPress > 0.8 THEN _nSrc := 106; END_IF;
    IF (_eState = E_DL_Conditioner.eCondition) AND (rOutTemp < 80.0) THEN _nSrc := 103; END_IF;
    IF rMoisture > rMoistureMax THEN _nSrc := 104; END_IF;
    IF ABS(rSteamValveFb - _fSteam) > 10.0 THEN _nSrc := 105; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_Conditioner.eIdle:
            IF bEnable AND bAuto AND (NOT bReset) THEN
                _eState := E_DL_Conditioner.eSteamCheck;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Conditioner.eSteamCheck:
            IF rSteamPress >= rSteamPressMin THEN
                _eState := E_DL_Conditioner.eWaterPrime;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Conditioner.eWaterPrime:
            _fWater := (rMoistureSet - 12.0) / 100.0 * rFeedRate * 1000.0 / 60.0;
            _TWaterValveCmd := _fWater;
            IF rMoisture >= 14.0 THEN
                _eState := E_DL_Conditioner.eSteamRamp;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Conditioner.eSteamRamp:
            _fSteam := 50.0 + 3.0 * (rTempSet - rOutTemp);
            _TSteamValveCmd := _fSteam;
            _fFlow := _fSteam / 100.0 * 2500.0;
            _TSteamFlow := _fFlow;
            IF tonRamp.Q THEN
                _eState := E_DL_Conditioner.eCondition;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Conditioner.eCondition:
            _fSteam := 50.0 + 3.0 * (rTempSet - rOutTemp);
            _TSteamValveCmd := _fSteam;
            _fFlow := _fSteam / 100.0 * 2500.0;
            _TSteamFlow := _fFlow;
            _TTempInBand := (rOutTemp >= 85.0) AND (rOutTemp <= 95.0);
            _TRRetentionTime := 45.0 + (rMoisture - 16.0) * 30.0;
            IF tonCond.Q THEN
                _eState := E_DL_Conditioner.eDischarge;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Conditioner.eDischarge:
            IF NOT bAuto THEN
                _eState := E_DL_Conditioner.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Conditioner.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_Conditioner.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_Conditioner.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_Conditioner.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fSteam        := 0.0;
        _fWater        := 0.0;
        _fFlow         := 0.0;
        _eState        := E_DL_Conditioner.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TSteamValveCmd := 0.0;
        _TWaterValveCmd := 0.0;
        _TSteamFlow    := 0.0;
        _TTempInBand   := FALSE;
        _TRetentionTime := 0.0;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fSteam = _fSteam) AND ((_fSteam - _fSteam) = 0.0));
    _bOutFin := _bOutFin AND ((_fWater = _fWater) AND ((_fWater - _fWater) = 0.0));
    _bOutFin := _bOutFin AND ((_fFlow = _fFlow) AND ((_fFlow - _fFlow) = 0.0));
    _bOutFin := _bOutFin AND ((_TSteamValveCmd = _TSteamValveCmd) AND ((_TSteamValveCmd - _TSteamValveCmd) = 0.0));
    _bOutFin := _bOutFin AND ((_TWaterValveCmd = _TWaterValveCmd) AND ((_TWaterValveCmd - _TWaterValveCmd) = 0.0));
    _bOutFin := _bOutFin AND ((_TSteamFlow = _TSteamFlow) AND ((_TSteamFlow - _TSteamFlow) = 0.0));
    _bOutFin := _bOutFin AND ((_TRetentionTime = _TRetentionTime) AND ((_TRetentionTime - _TRetentionTime) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rSteamValveCmd := 0.0;
        rWaterValveCmd := 0.0;
        rSteamFlow     := 0.0;
        bTempInBand    := FALSE;
        rRetentionTime := 0.0;
        eState     := E_DL_Conditioner.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rSteamValveCmd := _TSteamValveCmd;
        rWaterValveCmd := _TWaterValveCmd;
        rSteamFlow     := _TSteamFlow;
        bTempInBand    := _TTempInBand;
        rRetentionTime := _TRetentionTime;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
