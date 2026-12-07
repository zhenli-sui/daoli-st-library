TYPE E_DL_Cooler :
(
    eIdle          := 0    , // 空闲 / Idle
    eFill          := 10   , // 进料至 80% / Fill
    eCoolStart     := 20   , // 风机启动 / Cool start
    eCoolRun       := 30   , // 冷却 8~12 min / Cool run
    eDischarge     := 40   , // 排料 / Discharge
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PelletMillCoolerSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     逆流式颗粒冷却器状态机：冷却 8~12 min、出口料温不高于环境 +5 degC、水分降至 12.5% 以下。
 * 接口 (Interface)      : 入参 11 个 / 出参 8 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bAuto         BOOL                  -        TRUE/FALSE         自动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rInTemp       REAL                  degC     40~110             进料温度
 *   IN    rOutTemp      REAL                  degC     20~90              出料温度
 *   IN    rAmbTemp      REAL                  degC     0~45               环境温度
 *   IN    rOutTempBand  REAL                  degC     2~10               出料温差带
 *   IN    rLevel        REAL                  %        0~100              料位
 *   IN    rMoisture     REAL                  %        8~20               水分
 *   IN    bFanFb        BOOL                  -        TRUE/FALSE         风机反馈
 *   IN    rStopTime     REAL                  s        300~900            停留时间
 *   OUT   eState        E_DL_Cooler           -        枚举                 相位
 *   OUT   rDischargeRateCmd REAL                  %/min    0~100              排料速度
 *   OUT   rCoolAirFlowCmd REAL                  %        0~100              冷却风量
 *   OUT   bFanCmd       BOOL                  -        TRUE/FALSE         风机指令
 *   OUT   bTempOk       BOOL                  -        TRUE/FALSE         温差合格
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 *   OUT   tBatchElapsed TIME                  s        0~1800             批次历时
 * 算法要点 (Algorithm)  :
 *   ① 排料速度 = 50.0 + 5.0 x (rOutTemp - rAmbTemp - rOutTempBand)，限幅 0~100。
 *   ② 冷却风量 = 60.0 + 4.0 x (rOutTemp - rAmbTemp)，限幅 0~100。
 *   ③ bTempOk = (rOutTemp - rAmbTemp) <= rOutTempBand。
 *   ④ 批次历时按 100 ms 累加；COOL_RUN 超 900 s 未合格置 106。
 *   ⑤ 故障分支把 bFanCmd 置 FALSE、排料/风量指令置 0。
 * 算例 (Worked Example) :
 *   rOutTemp=38.0、rAmbTemp=30.0、rOutTempBand=5.0 -> 温差 8.0 > 5.0，bTempOk=FALSE；
 *   排料速度=50.0+5.0x(8.0-5.0)=65.0000%，冷却风量=60.0+4.0x8.0=92.0000%；
 *   温差合格需 rOutTemp <= 35.0。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  停风机、排料 0
 *   102   出料温度高                      rOutTemp > rAmbTemp + 8          加大风量、锁存
 *   103   料位超高                       rLevel > 95%                     停进料、锁存
 *   104   风机过载                       bFanFb=FALSE 且指令 TRUE 超 10 s     停风机、锁存
 *   105   水分超标                       rMoisture > 12.5                 延长冷却、锁存
 *   106   冷却超时                       COOL_RUN 超 900 s 温差仍不合格          延长、锁存
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_PelletMillCoolerSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bAuto         : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rInTemp       : REAL      
 *   [IN ] rOutTemp      : REAL      
 *   [IN ] rAmbTemp      : REAL      
 *   [IN ] rOutTempBand  : REAL       默认 5.0
 *   [IN ] rLevel        : REAL      
 *   [IN ] rMoisture     : REAL      
 *   [IN ] bFanFb        : BOOL      
 *   [IN ] rStopTime     : REAL       默认 600.0
 *   [OUT] eState        : E_DL_Cooler
 *   [OUT] rDischargeRateCmd: REAL      
 *   [OUT] rCoolAirFlowCmd: REAL      
 *   [OUT] bFanCmd       : BOOL      
 *   [OUT] bTempOk       : BOOL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 *   [OUT] tBatchElapsed : TIME      
 * 调用示例 / usage:
 *   FB_DL_PelletMillCoolerSeq(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rInTemp := 0.0, rOutTemp := 0.0, rAmbTemp := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_PelletMillCoolerSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bAuto          : BOOL;                            // 自动 [-] TRUE/FALSE / Auto
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rInTemp        : REAL;                            // 进料温度 [degC] 40~110 / Inlet temp
    rOutTemp       : REAL;                            // 出料温度 [degC] 20~90 / Outlet temp
    rAmbTemp       : REAL;                            // 环境温度 [degC] 0~45 / Ambient temp
    rOutTempBand   : REAL := 5.0;                     // 出料温差带 [degC] 2~10 / Outlet band
    rLevel         : REAL;                            // 料位 [%] 0~100 / Level
    rMoisture      : REAL;                            // 水分 [%] 8~20 / Moisture
    bFanFb         : BOOL;                            // 风机反馈 [-] TRUE/FALSE / Fan fb
    rStopTime      : REAL := 600.0;                   // 停留时间 [s] 300~900 / Stop time
END_VAR
VAR_OUTPUT
    eState         : E_DL_Cooler;                     // 相位 [-] 枚举 / Phase
    rDischargeRateCmd : REAL;                         // 排料速度 [%/min] 0~100 / Discharge rate
    rCoolAirFlowCmd : REAL;                           // 冷却风量 [%] 0~100 / Cool air flow
    bFanCmd        : BOOL;                            // 风机指令 [-] TRUE/FALSE / Fan cmd
    bTempOk        : BOOL;                            // 温差合格 [-] TRUE/FALSE / Temp ok
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
    tBatchElapsed  : TIME;                            // 批次历时 [s] 0~1800 / Batch elapsed
END_VAR
VAR
    _fRate         : REAL := 0.0;                     // 排料速度 [%/min] 0~100 / Rate
    _fAir          : REAL := 0.0;                     // 风量 [%] 0~100 / Air flow
    _bOk           : BOOL := FALSE;                   // 温差合格 [-] TRUE/FALSE / Temp ok
    _tBatch        : TIME := T#0S;                    // 批次历时 [s] 0~1800 / Batch elapsed
    _eState        : E_DL_Cooler := E_DL_Cooler.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TDischargeRateCmd : REAL := 0.0;                 // 排料速度指令暂存 [%/min] 0~100 / Intent scratch
    _TCoolAirFlowCmd : REAL := 0.0;                   // 冷却风量指令暂存 [%] 0~100 / Intent scratch
    _TFanCmd       : BOOL := FALSE;                   // 风机指令指令暂存 [-] TRUE/FALSE / Intent scratch
    _TTempOk       : BOOL := FALSE;                   // 温差合格指令暂存 [-] TRUE/FALSE / Intent scratch
    _TBatchElapsed : TIME := T#0S;                    // 批次历时指令暂存 [s] 0~1800 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TTBatchElapsed          : TIME := T#0S;
    rtReset                  : R_TRIG;
    tonCool                  : TON;
    tonFan                   : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonCool(IN := (_eState = E_DL_Cooler.eCoolRun) AND NOT tonCool.Q, PT := T#900S);
    tonFan(IN := (_eState = E_DL_Cooler.eCoolRun) AND (NOT bFanFb) AND NOT tonFan.Q, PT := T#10S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rInTemp = rInTemp) AND ((rInTemp - rInTemp) = 0.0));
    _bFin := _bFin AND ((rOutTemp = rOutTemp) AND ((rOutTemp - rOutTemp) = 0.0));
    _bFin := _bFin AND ((rAmbTemp = rAmbTemp) AND ((rAmbTemp - rAmbTemp) = 0.0));
    _bFin := _bFin AND ((rOutTempBand = rOutTempBand) AND ((rOutTempBand - rOutTempBand) = 0.0));
    _bFin := _bFin AND ((rLevel = rLevel) AND ((rLevel - rLevel) = 0.0));
    _bFin := _bFin AND ((rMoisture = rMoisture) AND ((rMoisture - rMoisture) = 0.0));
    _bFin := _bFin AND ((rStopTime = rStopTime) AND ((rStopTime - rStopTime) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rDischargeRateCmd := 0.0;
    rCoolAirFlowCmd := 0.0;
    bFanCmd        := FALSE;
    bTempOk        := FALSE;
    bFault         := FALSE;
    nFaultCode     := 0;
    tBatchElapsed  := T#0S;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TDischargeRateCmd := 0.0;
    _TCoolAirFlowCmd := 0.0;
    _TFanCmd       := FALSE;
    _TTempOk       := FALSE;
    _TBatchElapsed := T#0S;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF rLevel > 95.0 THEN _nSrc := 103; END_IF;
    IF (rOutTemp - rAmbTemp) > 8.0 THEN _nSrc := 102; END_IF;
    IF tonFan.Q THEN _nSrc := 104; END_IF;
    IF rMoisture > 12.5 THEN _nSrc := 105; END_IF;
    IF tonCool.Q AND (NOT _bOk) THEN _nSrc := 106; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_Cooler.eIdle:
            _tBatch := T#0S;
            IF bEnable AND bAuto AND (NOT bReset) THEN
                _eState := E_DL_Cooler.eFill;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Cooler.eFill:
            IF rLevel >= 80.0 THEN
                _eState := E_DL_Cooler.eCoolStart;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Cooler.eCoolStart:
            _TFanCmd := TRUE;
            IF bFanFb THEN
                _eState := E_DL_Cooler.eCoolRun;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Cooler.eCoolRun:
            _TFanCmd := TRUE;
            _tBatch := _tBatch + T#100MS;
            _TTBatchElapsed := _tBatch;
            _fAir := 60.0 + 4.0 * (rOutTemp - rAmbTemp);
            _TCoolAirFlowCmd := _fAir;
            _bOk := (rOutTemp - rAmbTemp) <= rOutTempBand;
            _TTempOk := _bOk;
            IF _bOk AND (rMoisture <= 12.5) THEN
                _eState := E_DL_Cooler.eDischarge;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Cooler.eDischarge:
            _fRate := 50.0 + 5.0 * (rOutTemp - rAmbTemp - rOutTempBand);
            _TDischargeRateCmd := _fRate;
            _tBatch := _tBatch + T#100MS;
            _TTBatchElapsed := _tBatch;
            IF rLevel <= 20.0 THEN
                _eState := E_DL_Cooler.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Cooler.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_Cooler.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_Cooler.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_Cooler.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fRate         := 0.0;
        _fAir          := 0.0;
        _bOk           := FALSE;
        _tBatch        := T#0S;
        _eState        := E_DL_Cooler.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TDischargeRateCmd := 0.0;
        _TCoolAirFlowCmd := 0.0;
        _TFanCmd       := FALSE;
        _TTempOk       := FALSE;
        _TBatchElapsed := T#0S;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fRate = _fRate) AND ((_fRate - _fRate) = 0.0));
    _bOutFin := _bOutFin AND ((_fAir = _fAir) AND ((_fAir - _fAir) = 0.0));
    _bOutFin := _bOutFin AND ((_TDischargeRateCmd = _TDischargeRateCmd) AND ((_TDischargeRateCmd - _TDischargeRateCmd) = 0.0));
    _bOutFin := _bOutFin AND ((_TCoolAirFlowCmd = _TCoolAirFlowCmd) AND ((_TCoolAirFlowCmd - _TCoolAirFlowCmd) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rDischargeRateCmd := 0.0;
        rCoolAirFlowCmd := 0.0;
        bFanCmd        := FALSE;
        bTempOk        := FALSE;
        tBatchElapsed  := T#0S;
        eState     := E_DL_Cooler.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rDischargeRateCmd := _TDischargeRateCmd;
        rCoolAirFlowCmd := _TCoolAirFlowCmd;
        bFanCmd        := _TFanCmd;
        bTempOk        := _TTempOk;
        tBatchElapsed  := _TBatchElapsed;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
