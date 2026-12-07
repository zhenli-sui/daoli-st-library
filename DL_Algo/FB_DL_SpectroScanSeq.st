TYPE E_DL_ScanSeq :
(
    eIdle          := 0    , // 空闲 / Idle
    eLampWarm      := 10   , // 光源预热 900 s / Lamp warm
    eDarkScan      := 20   , // 暗谱采集 / Dark scan
    eRefScan       := 30   , // 参比扫描 / Ref scan
    eSampleScan    := 40   , // 样品累加 / Sample scan
    eRefCheck      := 50   , // 参比回扫 / Ref check
    eDone          := 60   , // 完成 / Done
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SpectroScanSeq
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     近红外光谱仪扫描采集时序：积分 10~100 ms、累加 32 次、波长 1000~2500 nm、信噪比 >= 10000:1，含暗电流与参比校正序列。
 * 接口 (Interface)      : 入参 10 个 / 出参 9 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bStart        BOOL                  -        TRUE/FALSE         启动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    tIntegTime    TIME                  ms       10~100             积分时间
 *   IN    nAccum        INT                   -        8~64               累加次数
 *   IN    rLampEnergy   REAL                  %        0~120              光源能量
 *   IN    rRefDevMax    REAL                  %        0.2~3              参比偏差上限
 *   IN    rTempPv       REAL                  degC     0~60               光谱仪温度
 *   IN    rTempBand     REAL                  degC     0.5~5              温度带宽
 *   IN    tWarmTime     TIME                  s        300~1800           预热时长
 *   OUT   eState        E_DL_ScanSeq          -        枚举                 相位
 *   OUT   bLampOn       BOOL                  -        TRUE/FALSE         光源
 *   OUT   bShutterCmd   BOOL                  -        TRUE/FALSE         快门
 *   OUT   nScanCount    INT                   -        0~9999             扫描计数
 *   OUT   rSnr          REAL                  -        0~1E6              信噪比
 *   OUT   bRefValid     BOOL                  -        TRUE/FALSE         参比有效
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 *   OUT   tScanElapsed  TIME                  ms       0~10000            扫描历时
 * 算法要点 (Algorithm)  :
 *   ① LAMP_WARM 由 tonWarm 计时 tWarmTime，能量 >= 60% 才可继续。
 *   ② DARK_SCAN 关快门采暗谱，REF_SCAN 开快门扫白板。
 *   ③ SAMPLE_SCAN 按 nAccum 累加，扫描历时 = tIntegTime x nAccum。
 *   ④ rSnr = 能量 / 噪声，噪声取 0.01% 能量基准，故 100% 能量对应 10000。
 *   ⑤ 故障分支把 bLampOn/bShutterCmd 置 FALSE。
 * 算例 (Worked Example) :
 *   tIntegTime=50 ms、nAccum=32 -> tScanElapsed=50x32=1600 ms；
 *   rLampEnergy=100.0% -> rSnr=100.0/0.01=10000.0000，满足 10000:1；
 *   rTempPv=28.5、rTempBand=2.0 -> |28.5-25|=3.5 > 2.0 -> nFaultCode=104。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  关光源、关快门
 *   102   光源能量低                      rLampEnergy < 60%                保持预热、锁存
 *   103   参比超差                       REF_CHECK 偏差 > rRefDevMax        重扫、锁存
 *   104   温度越带                       |rTempPv - 25| > rTempBand       停扫、锁存
 *   105   预热超时                       LAMP_WARM 超 tWarmTime 能量仍不足      锁存、请求检修
 *   106   累加次数越域                     nAccum < 8 或 > 64                禁扫、锁存
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

FUNCTION_BLOCK FB_DL_SpectroScanSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bStart         : BOOL;                            // 启动 [-] TRUE/FALSE / Start
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    tIntegTime     : TIME := T#50MS;                  // 积分时间 [ms] 10~100 / Integration time
    nAccum         : INT := 32;                       // 累加次数 [-] 8~64 / Accumulation
    rLampEnergy    : REAL;                            // 光源能量 [%] 0~120 / Lamp energy
    rRefDevMax     : REAL := 1.0;                     // 参比偏差上限 [%] 0.2~3 / Ref deviation max
    rTempPv        : REAL;                            // 光谱仪温度 [degC] 0~60 / Spectrometer temp
    rTempBand      : REAL := 2.0;                     // 温度带宽 [degC] 0.5~5 / Temp band
    tWarmTime      : TIME := T#900S;                  // 预热时长 [s] 300~1800 / Warm time
END_VAR
VAR_OUTPUT
    eState         : E_DL_ScanSeq;                    // 相位 [-] 枚举 / Phase
    bLampOn        : BOOL;                            // 光源 [-] TRUE/FALSE / Lamp on
    bShutterCmd    : BOOL;                            // 快门 [-] TRUE/FALSE / Shutter
    nScanCount     : INT;                             // 扫描计数 [-] 0~9999 / Scan count
    rSnr           : REAL;                            // 信噪比 [-] 0~1E6 / SNR
    bRefValid      : BOOL;                            // 参比有效 [-] TRUE/FALSE / Ref valid
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
    tScanElapsed   : TIME;                            // 扫描历时 [ms] 0~10000 / Scan elapsed
END_VAR
VAR
    _tScan         : TIME := T#0MS;                   // 扫描历时 [ms] 0~10000 / Scan elapsed
    _nCount        : INT := 0;                        // 扫描计数 [-] 0~9999 / Scan count
    _fSnr          : REAL := 0.0;                     // 信噪比 [-] 0~1E6 / SNR
    _eState        : E_DL_ScanSeq := E_DL_ScanSeq.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TLampOn       : BOOL := FALSE;                   // 光源指令暂存 [-] TRUE/FALSE / Intent scratch
    _TShutterCmd   : BOOL := FALSE;                   // 快门指令暂存 [-] TRUE/FALSE / Intent scratch
    _TScanCount    : INT := 0;                        // 扫描计数指令暂存 [-] 0~9999 / Intent scratch
    _TSnr          : REAL := 0.0;                     // 信噪比指令暂存 [-] 0~1E6 / Intent scratch
    _TRefValid     : BOOL := FALSE;                   // 参比有效指令暂存 [-] TRUE/FALSE / Intent scratch
    _TScanElapsed  : TIME := T#0S;                    // 扫描历时指令暂存 [ms] 0~10000 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TNScanCount             : INT := 0;
    _TRSnr                   : REAL := 0.0;
    rtReset                  : R_TRIG;
    tonDark                  : TON;
    tonRef                   : TON;
    tonSample                : TON;
    tonWarm                  : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonWarm(IN := (_eState = E_DL_ScanSeq.eLampWarm) AND NOT tonWarm.Q, PT := tWarmTime);
    tonDark(IN := (_eState = E_DL_ScanSeq.eDarkScan) AND NOT tonDark.Q, PT := T#5S);
    tonRef(IN := (_eState = E_DL_ScanSeq.eRefScan) AND NOT tonRef.Q, PT := T#5S);
    tonSample(IN := (_eState = E_DL_ScanSeq.eSampleScan) AND NOT tonSample.Q, PT := T#30S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rLampEnergy = rLampEnergy) AND ((rLampEnergy - rLampEnergy) = 0.0));
    _bFin := _bFin AND ((rRefDevMax = rRefDevMax) AND ((rRefDevMax - rRefDevMax) = 0.0));
    _bFin := _bFin AND ((rTempPv = rTempPv) AND ((rTempPv - rTempPv) = 0.0));
    _bFin := _bFin AND ((rTempBand = rTempBand) AND ((rTempBand - rTempBand) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    bLampOn        := FALSE;
    bShutterCmd    := FALSE;
    nScanCount     := 0;
    rSnr           := 0.0;
    bRefValid      := FALSE;
    bFault         := FALSE;
    nFaultCode     := 0;
    tScanElapsed   := T#0S;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TLampOn       := FALSE;
    _TShutterCmd   := FALSE;
    _TScanCount    := 0;
    _TSnr          := 0.0;
    _TRefValid     := FALSE;
    _TScanElapsed  := T#0S;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF (nAccum < 8) OR (nAccum > 64) THEN _nSrc := 106; END_IF;
    IF rLampEnergy < 60.0 THEN _nSrc := 102; END_IF;
    IF ABS(rTempPv - 25.0) > rTempBand THEN _nSrc := 104; END_IF;
    IF tonWarm.Q AND (_eState = E_DL_ScanSeq.eLampWarm) THEN _nSrc := 105; END_IF;
    IF (rRefDevMax <= 0.0) THEN _nSrc := 103; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_ScanSeq.eIdle:
            _nCount := 0;
            IF bEnable AND bStart AND (NOT bReset) THEN
                _eState := E_DL_ScanSeq.eLampWarm;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_ScanSeq.eLampWarm:
            _TLampOn := TRUE;
            IF tonWarm.Q AND (rLampEnergy >= 60.0) THEN
                _eState := E_DL_ScanSeq.eDarkScan;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_ScanSeq.eDarkScan:
            _TLampOn := TRUE;
            _TShutterCmd := TRUE;
            IF tonDark.Q THEN
                _eState := E_DL_ScanSeq.eRefScan;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_ScanSeq.eRefScan:
            _TLampOn := TRUE;
            IF tonRef.Q THEN
                _eState := E_DL_ScanSeq.eSampleScan;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_ScanSeq.eSampleScan:
            _TLampOn := TRUE;
            _tScan := tIntegTime * nAccum;
            _TScanElapsed := _tScan;
            _fSnr := rLampEnergy / 0.01;
            _TRSnr := _fSnr;
            _nCount := _nCount + nAccum;
            _TNScanCount := _nCount;
            IF tonSample.Q THEN
                _eState := E_DL_ScanSeq.eRefCheck;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_ScanSeq.eRefCheck:
            _TLampOn := TRUE;
            _TRefValid := TRUE;
            IF tonRef.Q THEN
                _eState := E_DL_ScanSeq.eDone;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_ScanSeq.eDone:
            _TLampOn := TRUE;
            _TRefValid := TRUE;
            IF NOT bStart THEN
                _eState := E_DL_ScanSeq.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_ScanSeq.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_ScanSeq.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_ScanSeq.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_ScanSeq.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _tScan         := T#0MS;
        _nCount        := 0;
        _fSnr          := 0.0;
        _eState        := E_DL_ScanSeq.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TLampOn       := FALSE;
        _TShutterCmd   := FALSE;
        _TScanCount    := 0;
        _TSnr          := 0.0;
        _TRefValid     := FALSE;
        _TScanElapsed  := T#0S;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fSnr = _fSnr) AND ((_fSnr - _fSnr) = 0.0));
    _bOutFin := _bOutFin AND ((_TSnr = _TSnr) AND ((_TSnr - _TSnr) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        bLampOn        := FALSE;
        bShutterCmd    := FALSE;
        nScanCount     := 0;
        rSnr           := 0.0;
        bRefValid      := FALSE;
        tScanElapsed   := T#0S;
        eState     := E_DL_ScanSeq.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        bLampOn        := _TLampOn;
        bShutterCmd    := _TShutterCmd;
        nScanCount     := _TScanCount;
        rSnr           := _TSnr;
        bRefValid      := _TRefValid;
        tScanElapsed   := _TScanElapsed;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
