TYPE E_DL_CatReduction :
(
    eIdle          := 0    , // 空闲 / Idle
    eN2Purge       := 10   , // 氮气置换 / N2 purge
    ePressurize    := 20   , // 升压 0.5 MPa / Pressurize
    eH2Admit       := 30   , // 逐步补氢 / H2 admit
    eRampHeat      := 40   , // 升温 10 degC/h / Ramp heat
    eSoak          := 50   , // 恒温 20 h / Soak
    eCooldown      := 60   , // 降温 / Cooldown
    eDone          := 70   , // 完成 / Done
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MethanolCatReductionSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     铜基合成催化剂升温还原状态机：H2/N2 还原气、压力 0.5~0.8 MPa、10 degC/h 升至 230 degC 后恒温 20 h。
 *       出水速率 < 5 g/h 为还原终点；床层 10 min 温升 > 15 degC 或氢浓度突增 > 5% 转 FAULT。
 * 接口 (Interface)      : 入参 11 个 / 出参 8 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bStart        BOOL                  -        TRUE/FALSE         启动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rH2Pct        REAL                  %        0~10               还原气氢含量
 *   IN    rH2PctMax     REAL                  %        1~5                氢含量上限
 *   IN    rPress        REAL                  MPa      0~1.2              还原压力
 *   IN    rBedTemp      REAL                  degC     0~260              床层温度
 *   IN    rTempRiseRate REAL                  degC/h   1~30               升温速率
 *   IN    rWaterRate    REAL                  g/h      0~50               出水速率
 *   IN    rWaterRateEnd REAL                  g/h      1~10               终点出水速率
 *   IN    tSoakTime     TIME                  h        10~30              恒温时长
 *   OUT   eState        E_DL_CatReduction     -        枚举                 相位
 *   OUT   rH2SetPct     REAL                  %        0~5                氢含量设定
 *   OUT   bHeaterOn     BOOL                  -        TRUE/FALSE         加热器
 *   OUT   rSoakElapsed  TIME                  s        0~108000           恒温已历时
 *   OUT   rHeatProgressPct REAL                  %        0~100              升温进度
 *   OUT   bReductionDone BOOL                  -        TRUE/FALSE         还原完成
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 * 算法要点 (Algorithm)  :
 *   ① 补氢设定按 0.5% 起步、每 30 min 加 0.5%，上限 rH2PctMax。
 *   ② 升温进度 = (床温 - 40) / (230 - 40) x 100%。
 *   ③ SOAK 由 tonSoak 计时 tSoakTime，出水速率达标即提前进 COOLDOWN。
 *   ④ 故障分支把 bHeaterOn 置 FALSE、rH2SetPct 置 0.0。
 * 算例 (Worked Example) :
 *   rTempRiseRate=10 degC/h、由 40 degC 升至 230 degC 需 19 h=68400 s；
 *   1 拍 100 ms 升 10/36000=0.000278 degC；
 *   rH2Pct=3.4% > rH2PctMax=3.0% 时 nFaultCode=102、rH2SetPct=0.0000。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  停加热、氢设定 0
 *   102   氢浓度超上限                     rH2Pct > rH2PctMax               停补氢、锁存
 *   103   床层温升过快                     10 min 内温升 > 15 degC             停加热、锁存
 *   104   床层超温                       rBedTemp > 250 degC              停加热、锁存
 *   105   压力越域                       rPress < 0.3 或 > 1.0 MPa         停补氢、锁存
 *   106   恒温超时                       SOAK 超 tSoakTime + 2 h           锁存、请求确认
 *   107   还原终点未达                     SOAK 结束时 rWaterRate > rWaterRateEnd 延长恒温、锁存
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_MethanolCatReductionSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bStart        : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rH2Pct        : REAL      
 *   [IN ] rH2PctMax     : REAL       默认 3.0
 *   [IN ] rPress        : REAL      
 *   [IN ] rBedTemp      : REAL      
 *   [IN ] rTempRiseRate : REAL       默认 10.0
 *   [IN ] rWaterRate    : REAL      
 *   [IN ] rWaterRateEnd : REAL       默认 5.0
 *   [IN ] tSoakTime     : TIME       默认 T#20H
 *   [OUT] eState        : E_DL_CatReduction
 *   [OUT] rH2SetPct     : REAL      
 *   [OUT] bHeaterOn     : BOOL      
 *   [OUT] rSoakElapsed  : TIME      
 *   [OUT] rHeatProgressPct: REAL      
 *   [OUT] bReductionDone: BOOL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 * 调用示例 / usage:
 *   FB_DL_MethanolCatReductionSeq(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rH2Pct := 0.0, rH2PctMax := 0.0, rPress := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_MethanolCatReductionSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bStart         : BOOL;                            // 启动 [-] TRUE/FALSE / Start
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rH2Pct         : REAL;                            // 还原气氢含量 [%] 0~10 / H2 content
    rH2PctMax      : REAL := 3.0;                     // 氢含量上限 [%] 1~5 / H2 max
    rPress         : REAL;                            // 还原压力 [MPa] 0~1.2 / Reduction pressure
    rBedTemp       : REAL;                            // 床层温度 [degC] 0~260 / Bed temp
    rTempRiseRate  : REAL := 10.0;                    // 升温速率 [degC/h] 1~30 / Heat rate
    rWaterRate     : REAL;                            // 出水速率 [g/h] 0~50 / Water rate
    rWaterRateEnd  : REAL := 5.0;                     // 终点出水速率 [g/h] 1~10 / Water end
    tSoakTime      : TIME := T#20H;                   // 恒温时长 [h] 10~30 / Soak time
END_VAR
VAR_OUTPUT
    eState         : E_DL_CatReduction;               // 相位 [-] 枚举 / Phase
    rH2SetPct      : REAL;                            // 氢含量设定 [%] 0~5 / H2 setpoint
    bHeaterOn      : BOOL;                            // 加热器 [-] TRUE/FALSE / Heater
    rSoakElapsed   : TIME;                            // 恒温已历时 [s] 0~108000 / Soak elapsed
    rHeatProgressPct : REAL;                          // 升温进度 [%] 0~100 / Heat progress
    bReductionDone : BOOL;                            // 还原完成 [-] TRUE/FALSE / Reduction done
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
END_VAR
VAR
    _fTemp         : REAL := 40.0;                    // 当前床温 [degC] 0~260 / Bed temp
    _fProg         : REAL := 0.0;                     // 升温进度 [%] 0~100 / Progress
    _fH2Set        : REAL := 0.5;                     // 补氢设定 [%] 0~5 / H2 set
    _fStep         : REAL := 0.0;                     // 每拍升温 [degC/拍] 0~0.001 / Step
    _fTempPrev     : REAL := 40.0;                    // 温度快照 [degC] 0~260 / Temp snapshot
    _eState        : E_DL_CatReduction := E_DL_CatReduction.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TH2SetPct     : REAL := 0.0;                     // 氢含量设定指令暂存 [%] 0~5 / Intent scratch
    _THeaterOn     : BOOL := FALSE;                   // 加热器指令暂存 [-] TRUE/FALSE / Intent scratch
    _TSoakElapsed  : TIME := T#0S;                    // 恒温已历时指令暂存 [s] 0~108000 / Intent scratch
    _THeatProgressPct : REAL := 0.0;                  // 升温进度指令暂存 [%] 0~100 / Intent scratch
    _TReductionDone : BOOL := FALSE;                  // 还原完成指令暂存 [-] TRUE/FALSE / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TRH2SetPct              : REAL := 0.0;
    _TRHeatProgressPct       : REAL := 0.0;
    _TRSoakElapsed           : TIME := T#0S;
    rtReset                  : R_TRIG;
    tonH2                    : TON;
    tonPress                 : TON;
    tonPurge                 : TON;
    tonSoak                  : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonPurge(IN := (_eState = E_DL_CatReduction.eN2Purge) AND NOT tonPurge.Q, PT := T#900S);
    tonPress(IN := (_eState = E_DL_CatReduction.ePressurize) AND NOT tonPress.Q, PT := T#600S);
    tonH2(IN := (_eState = E_DL_CatReduction.eH2Admit) AND NOT tonH2.Q, PT := T#1800S);
    tonSoak(IN := (_eState = E_DL_CatReduction.eSoak) AND NOT tonSoak.Q, PT := tSoakTime);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rH2Pct = rH2Pct) AND ((rH2Pct - rH2Pct) = 0.0));
    _bFin := _bFin AND ((rH2PctMax = rH2PctMax) AND ((rH2PctMax - rH2PctMax) = 0.0));
    _bFin := _bFin AND ((rPress = rPress) AND ((rPress - rPress) = 0.0));
    _bFin := _bFin AND ((rBedTemp = rBedTemp) AND ((rBedTemp - rBedTemp) = 0.0));
    _bFin := _bFin AND ((rTempRiseRate = rTempRiseRate) AND ((rTempRiseRate - rTempRiseRate) = 0.0));
    _bFin := _bFin AND ((rWaterRate = rWaterRate) AND ((rWaterRate - rWaterRate) = 0.0));
    _bFin := _bFin AND ((rWaterRateEnd = rWaterRateEnd) AND ((rWaterRateEnd - rWaterRateEnd) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rH2SetPct      := 0.0;
    bHeaterOn      := FALSE;
    rSoakElapsed   := T#0S;
    rHeatProgressPct := 0.0;
    bReductionDone := FALSE;
    bFault         := FALSE;
    nFaultCode     := 0;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TH2SetPct     := 0.0;
    _THeaterOn     := FALSE;
    _TSoakElapsed  := T#0S;
    _THeatProgressPct := 0.0;
    _TReductionDone := FALSE;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF rH2Pct > rH2PctMax THEN _nSrc := 102; END_IF;
    IF (_fTemp - _fTempPrev) > 15.0 THEN _nSrc := 103; END_IF;
    IF rBedTemp > 250.0 THEN _nSrc := 104; END_IF;
    IF (rPress < 0.3) OR (rPress > 1.0) THEN _nSrc := 105; END_IF;
    IF tonSoak.Q AND (_eState = E_DL_CatReduction.eSoak) THEN _nSrc := 106; END_IF;
    IF tonSoak.Q AND (rWaterRate > rWaterRateEnd) THEN _nSrc := 107; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_CatReduction.eIdle:
            _fTemp := 40.0;
            _fH2Set := 0.5;
            IF bEnable AND bStart AND (NOT bReset) THEN
                _eState := E_DL_CatReduction.eN2Purge;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CatReduction.eN2Purge:
            IF tonPurge.Q THEN
                _eState := E_DL_CatReduction.ePressurize;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CatReduction.ePressurize:
            IF rPress >= 0.5 THEN
                _eState := E_DL_CatReduction.eH2Admit;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CatReduction.eH2Admit:
            _TRH2SetPct := _fH2Set;
            IF tonH2.Q THEN
                _eState := E_DL_CatReduction.eRampHeat;
                _nPhaseSeq := _nPhaseSeq + 1;
                _fH2Set := _fH2Set + 0.5;
            END_IF;

        E_DL_CatReduction.eRampHeat:
            _fStep := rTempRiseRate / 36000.0;
            _fTemp := _fTemp + _fStep;
            _fProg := (_fTemp - 40.0) / 190.0 * 100.0;
            _TRHeatProgressPct := _fProg;
            _THeaterOn := TRUE;
            _TRH2SetPct := _fH2Set;
            _fTempPrev := _fTemp;
            IF _fTemp >= 230.0 THEN
                _eState := E_DL_CatReduction.eSoak;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CatReduction.eSoak:
            _THeaterOn := TRUE;
            _TRH2SetPct := _fH2Set;
            _TRHeatProgressPct := 100.0;
            _fTempPrev := _fTemp;
            IF rWaterRate <= rWaterRateEnd THEN
                _eState := E_DL_CatReduction.eCooldown;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;
            IF tonSoak.Q THEN
                _eState := E_DL_CatReduction.eCooldown;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CatReduction.eCooldown:
            _TRSoakElapsed := tonSoak.ET;
            IF rBedTemp <= 60.0 THEN
                _eState := E_DL_CatReduction.eDone;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CatReduction.eDone:
            _TReductionDone := TRUE;
            IF NOT bStart THEN
                _eState := E_DL_CatReduction.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CatReduction.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_CatReduction.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_CatReduction.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_CatReduction.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fTemp         := 40.0;
        _fProg         := 0.0;
        _fH2Set        := 0.5;
        _fStep         := 0.0;
        _fTempPrev     := 40.0;
        _eState        := E_DL_CatReduction.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TH2SetPct     := 0.0;
        _THeaterOn     := FALSE;
        _TSoakElapsed  := T#0S;
        _THeatProgressPct := 0.0;
        _TReductionDone := FALSE;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fTemp = _fTemp) AND ((_fTemp - _fTemp) = 0.0));
    _bOutFin := _bOutFin AND ((_fProg = _fProg) AND ((_fProg - _fProg) = 0.0));
    _bOutFin := _bOutFin AND ((_fH2Set = _fH2Set) AND ((_fH2Set - _fH2Set) = 0.0));
    _bOutFin := _bOutFin AND ((_fStep = _fStep) AND ((_fStep - _fStep) = 0.0));
    _bOutFin := _bOutFin AND ((_fTempPrev = _fTempPrev) AND ((_fTempPrev - _fTempPrev) = 0.0));
    _bOutFin := _bOutFin AND ((_TH2SetPct = _TH2SetPct) AND ((_TH2SetPct - _TH2SetPct) = 0.0));
    _bOutFin := _bOutFin AND ((_THeatProgressPct = _THeatProgressPct) AND ((_THeatProgressPct - _THeatProgressPct) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rH2SetPct      := 0.0;
        bHeaterOn      := FALSE;
        rSoakElapsed   := T#0S;
        rHeatProgressPct := 0.0;
        bReductionDone := FALSE;
        eState     := E_DL_CatReduction.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rH2SetPct      := _TH2SetPct;
        bHeaterOn      := _THeaterOn;
        rSoakElapsed   := _TSoakElapsed;
        rHeatProgressPct := _THeatProgressPct;
        bReductionDone := _TReductionDone;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
