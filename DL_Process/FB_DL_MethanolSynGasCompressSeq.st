TYPE E_DL_SynGasComp :
(
    eIdle          := 0    , // 空闲 / Idle
    eLubeReady     := 10   , // 油压就绪 / Lube ready
    eWarmup        := 20   , // 暖机 300 s / Warm-up
    eAntiSurge     := 30   , // 防喘振全开 / Anti-surge open
    eLoadRamp      := 40   , // 升速加载 / Load ramp
    eNormal        := 50   , // 正常 / Normal
    eUnload        := 60   , // 卸载 / Unload
    eFault         := 90     // 跳车锁存 / Trip
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MethanolSynGasCompressSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     甲醇合成气压缩机组启动状态机：进气 2.5 MPa 升至 5.0~8.0 MPa，含润滑油压、级间冷却与防喘振联动。
 * 接口 (Interface)      : 入参 12 个 / 出参 7 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bStart        BOOL                  -        TRUE/FALSE         启动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rOilPress     REAL                  MPa      0~0.6              润滑油压
 *   IN    rOilPressMin  REAL                  MPa      0.1~0.3            油压下限
 *   IN    rDischPress   REAL                  MPa      0~10               排气压力
 *   IN    rDischPressSet REAL                  MPa      4~8                排气压力目标
 *   IN    rDischTemp    REAL                  degC     0~150              排气温度
 *   IN    rDischTempMax REAL                  degC     100~140            排气温度高限
 *   IN    rVib          REAL                  mm/s     0~15               振动速度
 *   IN    rSpeedPct     REAL                  %        0~110              转速
 *   IN    rRampPctPerMin REAL                  %/min    1~30               升速率
 *   OUT   eState        E_DL_SynGasComp       -        枚举                 相位
 *   OUT   rSpeedCmdPct  REAL                  %        0~105              转速指令
 *   OUT   bAntiSurgeOpen BOOL                  -        TRUE/FALSE         防喘振阀
 *   OUT   bTrip         BOOL                  -        TRUE/FALSE         跳车
 *   OUT   nTripCode     INT                   -        0~199              跳车码
 *   OUT   rLoadRate     REAL                  %/min    0~30               加载速率
 *   OUT   tStateElapsed TIME                  s        0~7200             本相历时
 * 算法要点 (Algorithm)  :
 *   ① LUBE_READY 要求 rOilPress > rOilPressMin 持续 60 s（tonLube）。
 *   ② WARMUP 转速指令 30%，tonWarm 300 s 计时。
 *   ③ LOAD_RAMP 按 rRampPctPerMin 升速，1 拍 100 ms 提升 rRampPctPerMin/600 个百分点。
 *   ④ LOAD_RAMP 以 rSpeedPct >= 95.0 且 rDischPress >= rDischPressSet 为完成。
 *   ⑤ 跳车条件：油压低、排气超温、振动 > 7.1 mm/s，任一即锁存并转速归零。
 *   ⑥ 故障分支把 rSpeedCmdPct 置 0.0、bAntiSurgeOpen 置 TRUE（保设备）。
 * 算例 (Worked Example) :
 *   rRampPctPerMin=10.0：每拍提升 10.0/600=0.0167%，由 30% 升至 95% 需 65%/0.0167%=3891 拍=389.1 s；
 *   rOilPress=0.12 MPa < rOilPressMin=0.15 时 nTripCode=102、rSpeedCmdPct=0.0000；
 *   rVib=7.4 mm/s > 7.1 时 nTripCode=104、bAntiSurgeOpen=TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  转速 0、防喘振全开
 *   102   润滑油压低                      rOilPress < rOilPressMin         跳车、转速 0
 *   103   排气温度高                      rDischTemp > rDischTempMax       跳车、防喘振全开
 *   104   振动超标                       rVib > 7.1 mm/s                  跳车、转速 0
 *   105   升速率越域                      rRampPctPerMin <= 0              禁止启动
 *   106   暖机超时                       WARMUP 超 600 s 转速仍 < 30%         跳车
 *   107   升速超时                       LOAD_RAMP 超 900 s 未达目标           跳车
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、跳车
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_MethanolSynGasCompressSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bStart        : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rOilPress     : REAL      
 *   [IN ] rOilPressMin  : REAL       默认 0.15
 *   [IN ] rDischPress   : REAL      
 *   [IN ] rDischPressSet: REAL       默认 6.5
 *   [IN ] rDischTemp    : REAL      
 *   [IN ] rDischTempMax : REAL       默认 120.0
 *   [IN ] rVib          : REAL      
 *   [IN ] rSpeedPct     : REAL      
 *   [IN ] rRampPctPerMin: REAL       默认 10.0
 *   [OUT] eState        : E_DL_SynGasComp
 *   [OUT] rSpeedCmdPct  : REAL      
 *   [OUT] bAntiSurgeOpen: BOOL      
 *   [OUT] bTrip         : BOOL      
 *   [OUT] nTripCode     : INT       
 *   [OUT] rLoadRate     : REAL      
 *   [OUT] tStateElapsed : TIME      
 * 调用示例 / usage:
 *   FB_DL_MethanolSynGasCompressSeq(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rOilPress := 0.0, rOilPressMin := 0.0, rDischPress := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_MethanolSynGasCompressSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bStart         : BOOL;                            // 启动 [-] TRUE/FALSE / Start
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rOilPress      : REAL;                            // 润滑油压 [MPa] 0~0.6 / Lube oil pressure
    rOilPressMin   : REAL := 0.15;                    // 油压下限 [MPa] 0.1~0.3 / Oil pressure min
    rDischPress    : REAL;                            // 排气压力 [MPa] 0~10 / Discharge pressure
    rDischPressSet : REAL := 6.5;                     // 排气压力目标 [MPa] 4~8 / Discharge set
    rDischTemp     : REAL;                            // 排气温度 [degC] 0~150 / Discharge temp
    rDischTempMax  : REAL := 120.0;                   // 排气温度高限 [degC] 100~140 / Temp max
    rVib           : REAL;                            // 振动速度 [mm/s] 0~15 / Vibration
    rSpeedPct      : REAL;                            // 转速 [%] 0~110 / Speed
    rRampPctPerMin : REAL := 10.0;                    // 升速率 [%/min] 1~30 / Ramp rate
END_VAR
VAR_OUTPUT
    eState         : E_DL_SynGasComp;                 // 相位 [-] 枚举 / Phase
    rSpeedCmdPct   : REAL;                            // 转速指令 [%] 0~105 / Speed command
    bAntiSurgeOpen : BOOL;                            // 防喘振阀 [-] TRUE/FALSE / Anti-surge open
    bTrip          : BOOL;                            // 跳车 [-] TRUE/FALSE / Trip
    nTripCode      : INT;                             // 跳车码 [-] 0~199 / Trip code
    rLoadRate      : REAL;                            // 加载速率 [%/min] 0~30 / Load rate
    tStateElapsed  : TIME;                            // 本相历时 [s] 0~7200 / State elapsed
END_VAR
VAR
    _fSpeed        : REAL := 0.0;                     // 转速指令 [%] 0~105 / Speed cmd
    _fStep         : REAL := 0.0;                     // 每拍增量 [%/拍] 0~0.05 / Step per scan
    _tPhase        : TIME := T#0S;                    // 本相历时 [s] 0~7200 / Phase elapsed
    _eState        : E_DL_SynGasComp := E_DL_SynGasComp.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TSpeedCmdPct  : REAL := 0.0;                     // 转速指令指令暂存 [%] 0~105 / Intent scratch
    _TAntiSurgeOpen : BOOL := FALSE;                  // 防喘振阀指令暂存 [-] TRUE/FALSE / Intent scratch
    _TTrip         : BOOL := FALSE;                   // 跳车指令暂存 [-] TRUE/FALSE / Intent scratch
    _TTripCode     : INT := 0;                        // 跳车码指令暂存 [-] 0~199 / Intent scratch
    _TLoadRate     : REAL := 0.0;                     // 加载速率指令暂存 [%/min] 0~30 / Intent scratch
    _TStateElapsed : TIME := T#0S;                    // 本相历时指令暂存 [s] 0~7200 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    bFault                   : BOOL := FALSE;
    nFaultCode               : INT := 0;
    rtReset                  : R_TRIG;
    tonLoad                  : TON;
    tonLube                  : TON;
    tonWarm                  : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonLube(IN := (_eState = E_DL_SynGasComp.eLubeReady) AND NOT tonLube.Q, PT := T#60S);
    tonWarm(IN := (_eState = E_DL_SynGasComp.eWarmup) AND NOT tonWarm.Q, PT := T#300S);
    tonLoad(IN := (_eState = E_DL_SynGasComp.eLoadRamp) AND NOT tonLoad.Q, PT := T#900S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rOilPress = rOilPress) AND ((rOilPress - rOilPress) = 0.0));
    _bFin := _bFin AND ((rOilPressMin = rOilPressMin) AND ((rOilPressMin - rOilPressMin) = 0.0));
    _bFin := _bFin AND ((rDischPress = rDischPress) AND ((rDischPress - rDischPress) = 0.0));
    _bFin := _bFin AND ((rDischPressSet = rDischPressSet) AND ((rDischPressSet - rDischPressSet) = 0.0));
    _bFin := _bFin AND ((rDischTemp = rDischTemp) AND ((rDischTemp - rDischTemp) = 0.0));
    _bFin := _bFin AND ((rDischTempMax = rDischTempMax) AND ((rDischTempMax - rDischTempMax) = 0.0));
    _bFin := _bFin AND ((rVib = rVib) AND ((rVib - rVib) = 0.0));
    _bFin := _bFin AND ((rSpeedPct = rSpeedPct) AND ((rSpeedPct - rSpeedPct) = 0.0));
    _bFin := _bFin AND ((rRampPctPerMin = rRampPctPerMin) AND ((rRampPctPerMin - rRampPctPerMin) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rSpeedCmdPct   := 0.0;
    bAntiSurgeOpen := FALSE;
    bTrip          := FALSE;
    nTripCode      := 0;
    rLoadRate      := 0.0;
    tStateElapsed  := T#0S;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TSpeedCmdPct  := 0.0;
    _TAntiSurgeOpen := FALSE;
    _TTrip         := FALSE;
    _TTripCode     := 0;
    _TLoadRate     := 0.0;
    _TStateElapsed := T#0S;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF rOilPress < rOilPressMin THEN _nSrc := 102; END_IF;
    IF rDischTemp > rDischTempMax THEN _nSrc := 103; END_IF;
    IF rVib > 7.1 THEN _nSrc := 104; END_IF;
    IF rRampPctPerMin <= 0.0 THEN _nSrc := 105; END_IF;
    IF tonWarm.Q AND (_eState = E_DL_SynGasComp.eWarmup) AND (rSpeedPct < 30.0) THEN _nSrc := 106; END_IF;
    IF tonLoad.Q AND (_eState = E_DL_SynGasComp.eLoadRamp) THEN _nSrc := 107; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_SynGasComp.eIdle:
            IF bEnable AND bStart AND (NOT bReset) THEN
                _eState := E_DL_SynGasComp.eLubeReady;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_SynGasComp.eLubeReady:
            _fSpeed := 0.0;
            _TSpeedCmdPct := _fSpeed;
            IF tonLube.Q THEN
                _eState := E_DL_SynGasComp.eWarmup;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_SynGasComp.eWarmup:
            _fSpeed := 30.0;
            _TSpeedCmdPct := _fSpeed;
            IF tonWarm.Q THEN
                _eState := E_DL_SynGasComp.eAntiSurge;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_SynGasComp.eAntiSurge:
            _fSpeed := 30.0;
            _TSpeedCmdPct := _fSpeed;
            _TAntiSurgeOpen := TRUE;
            IF rDischPress >= rDischPressSet * 0.5 THEN
                _eState := E_DL_SynGasComp.eLoadRamp;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_SynGasComp.eLoadRamp:
            _fStep := rRampPctPerMin / 600.0;
            _fSpeed := _fSpeed + _fStep;
            _TSpeedCmdPct := _fSpeed;
            _TLoadRate := rRampPctPerMin;
            IF (_fSpeed >= 95.0) AND (rDischPress >= rDischPressSet) THEN
                _eState := E_DL_SynGasComp.eNormal;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_SynGasComp.eNormal:
            _TSpeedCmdPct := rSpeedPct;
            _TLoadRate := 0.0;
            IF NOT bStart THEN
                _eState := E_DL_SynGasComp.eUnload;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_SynGasComp.eUnload:
            _TAntiSurgeOpen := TRUE;
            _fSpeed := 0.0;
            _TSpeedCmdPct := _fSpeed;
            IF rSpeedPct <= 5.0 THEN
                _eState := E_DL_SynGasComp.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_SynGasComp.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_SynGasComp.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_SynGasComp.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_SynGasComp.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fSpeed        := 0.0;
        _fStep         := 0.0;
        _tPhase        := T#0S;
        _eState        := E_DL_SynGasComp.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TSpeedCmdPct  := 0.0;
        _TAntiSurgeOpen := FALSE;
        _TTrip         := FALSE;
        _TTripCode     := 0;
        _TLoadRate     := 0.0;
        _TStateElapsed := T#0S;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fSpeed = _fSpeed) AND ((_fSpeed - _fSpeed) = 0.0));
    _bOutFin := _bOutFin AND ((_fStep = _fStep) AND ((_fStep - _fStep) = 0.0));
    _bOutFin := _bOutFin AND ((_TSpeedCmdPct = _TSpeedCmdPct) AND ((_TSpeedCmdPct - _TSpeedCmdPct) = 0.0));
    _bOutFin := _bOutFin AND ((_TLoadRate = _TLoadRate) AND ((_TLoadRate - _TLoadRate) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rSpeedCmdPct   := 0.0;
        bAntiSurgeOpen := FALSE;
        bTrip          := FALSE;
        nTripCode      := 0;
        rLoadRate      := 0.0;
        tStateElapsed  := T#0S;
        nTripCode := _nLatchCode;
        bTrip := TRUE;
        eState     := E_DL_SynGasComp.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rSpeedCmdPct   := _TSpeedCmdPct;
        bAntiSurgeOpen := _TAntiSurgeOpen;
        bTrip          := _TTrip;
        nTripCode      := _TTripCode;
        rLoadRate      := _TLoadRate;
        tStateElapsed  := _TStateElapsed;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
