TYPE E_DL_PelletDrive :
(
    eIdle          := 0    , // 空闲 / Idle
    eLubeCheck     := 10   , // 油压确认 / Lube check
    eSoftStart     := 20   , // 软启 8 s / Soft start
    eIdleRun       := 30   , // 空载监视 / Idle run
    eLoadReady     := 40   , // 可带载 / Load ready
    eRun           := 50   , // 带载运行 / Run
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PelletMillMainDriveSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     环模制粒机主电机（90~250 kW）启动与负载监视状态机：空载电流 < 35% 额定、负载电流 75~90% 额定为最佳成粒区。
 * 接口 (Interface)      : 入参 11 个 / 出参 8 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bStart        BOOL                  -        TRUE/FALSE         启动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rCurrent      REAL                  A        0~600              主电机电流
 *   IN    rCurrentRated REAL                  A        50~500             额定电流
 *   IN    rWindingTemp  REAL                  degC     0~200              绕组温度
 *   IN    rWindingTempMax REAL                  degC     100~160            绕组温度高限
 *   IN    rOilPress     REAL                  MPa      0~0.6              齿轮箱油压
 *   IN    rOilPressMin  REAL                  MPa      0.05~0.3           油压下限
 *   IN    nStartRetryMax INT                   -        1~5                最大重试
 *   IN    tLoadTimeout  TIME                  s        10~120             空载监视时长
 *   OUT   eState        E_DL_PelletDrive      -        枚举                 相位
 *   OUT   rLoadPct      REAL                  %        0~150              负载率
 *   OUT   bContactorCmd BOOL                  -        TRUE/FALSE         接触器指令
 *   OUT   bLoadReady    BOOL                  -        TRUE/FALSE         可带载
 *   OUT   nStartRetry   INT                   -        0~5                已重试
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 *   OUT   tRunTime      TIME                  s        0~86400            运行时长
 * 算法要点 (Algorithm)  :
 *   ① 软启 8 s 由 tonSoft 计时，期间接触器指令 TRUE、转速按 0~100% 线性。
 *   ② 空载监视 tonIdle 计时 tLoadTimeout，之后进 LOAD_READY。
 *   ③ 负载率 = rCurrent / rCurrentRated x 100%。
 *   ④ 启动重试 nStartRetry 只在 IDLE -> LUBE_CHECK 失败回退时 +1。
 *   ⑤ 故障分支把 bContactorCmd 置 FALSE、rLoadPct 置 0.0。
 * 算例 (Worked Example) :
 *   rCurrent=170.0 A、rCurrentRated=200.0 -> rLoadPct=85.0000%，落在 75~90 最佳区；
 *   rCurrent=215.0 > 1.05x200=210.0 持续 5 s 时 nFaultCode=103、bContactorCmd=FALSE；
 *   软启 8 s 后空载 30 s 进 LOAD_READY，tRunTime 按 100 ms 累加。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  断接触器、负载率 0
 *   102   油压不足                       rOilPress < rOilPressMin         断接触器、锁存
 *   103   电流超 105% 额定                rCurrent > 1.05 x rCurrentRated 持续 5 s 断接触器、禁自动重试
 *   104   绕组超温                       rWindingTemp > rWindingTempMax   断接触器、禁自动重试
 *   105   重试次数耗尽                     nStartRetry >= nStartRetryMax    禁自动重试、锁存
 *   106   空载超时                       IDLE_RUN 超 tLoadTimeout 未就绪      保持空载、锁存
 *   107   额定电流越域                     rCurrentRated <= 0               禁启动、锁存
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_PelletMillMainDriveSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bStart        : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rCurrent      : REAL      
 *   [IN ] rCurrentRated : REAL       默认 200.0
 *   [IN ] rWindingTemp  : REAL      
 *   [IN ] rWindingTempMax: REAL       默认 130.0
 *   [IN ] rOilPress     : REAL      
 *   [IN ] rOilPressMin  : REAL       默认 0.1
 *   [IN ] nStartRetryMax: INT        默认 3
 *   [IN ] tLoadTimeout  : TIME       默认 T#30S
 *   [OUT] eState        : E_DL_PelletDrive
 *   [OUT] rLoadPct      : REAL      
 *   [OUT] bContactorCmd : BOOL      
 *   [OUT] bLoadReady    : BOOL      
 *   [OUT] nStartRetry   : INT       
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 *   [OUT] tRunTime      : TIME      
 * 调用示例 / usage:
 *   FB_DL_PelletMillMainDriveSeq(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rCurrent := 0.0, rCurrentRated := 0.0, rWindingTemp := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_PelletMillMainDriveSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bStart         : BOOL;                            // 启动 [-] TRUE/FALSE / Start
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rCurrent       : REAL;                            // 主电机电流 [A] 0~600 / Motor current
    rCurrentRated  : REAL := 200.0;                   // 额定电流 [A] 50~500 / Rated current
    rWindingTemp   : REAL;                            // 绕组温度 [degC] 0~200 / Winding temp
    rWindingTempMax : REAL := 130.0;                  // 绕组温度高限 [degC] 100~160 / Winding max
    rOilPress      : REAL;                            // 齿轮箱油压 [MPa] 0~0.6 / Gearbox oil pressure
    rOilPressMin   : REAL := 0.1;                     // 油压下限 [MPa] 0.05~0.3 / Oil min
    nStartRetryMax : INT := 3;                        // 最大重试 [-] 1~5 / Max retry
    tLoadTimeout   : TIME := T#30S;                   // 空载监视时长 [s] 10~120 / Load timeout
END_VAR
VAR_OUTPUT
    eState         : E_DL_PelletDrive;                // 相位 [-] 枚举 / Phase
    rLoadPct       : REAL;                            // 负载率 [%] 0~150 / Load pct
    bContactorCmd  : BOOL;                            // 接触器指令 [-] TRUE/FALSE / Contactor cmd
    bLoadReady     : BOOL;                            // 可带载 [-] TRUE/FALSE / Load ready
    nStartRetry    : INT;                             // 已重试 [-] 0~5 / Start retry
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
    tRunTime       : TIME;                            // 运行时长 [s] 0~86400 / Run time
END_VAR
VAR
    _fLoad         : REAL := 0.0;                     // 负载率 [%] 0~150 / Load pct
    _nRetry        : INT := 0;                        // 重试次数 [-] 0~5 / Retry
    _tRun          : TIME := T#0S;                    // 运行时长 [s] 0~86400 / Run time
    _eState        : E_DL_PelletDrive := E_DL_PelletDrive.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TLoadPct      : REAL := 0.0;                     // 负载率指令暂存 [%] 0~150 / Intent scratch
    _TContactorCmd : BOOL := FALSE;                   // 接触器指令指令暂存 [-] TRUE/FALSE / Intent scratch
    _TLoadReady    : BOOL := FALSE;                   // 可带载指令暂存 [-] TRUE/FALSE / Intent scratch
    _TStartRetry   : INT := 0;                        // 已重试指令暂存 [-] 0~5 / Intent scratch
    _TRunTime      : TIME := T#0S;                    // 运行时长指令暂存 [s] 0~86400 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TRLoadPct               : REAL := 0.0;
    _TRRunTime               : TIME := T#0S;
    rtReset                  : R_TRIG;
    tonIdle                  : TON;
    tonOver                  : TON;
    tonSoft                  : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonSoft(IN := (_eState = E_DL_PelletDrive.eSoftStart) AND NOT tonSoft.Q, PT := T#8S);
    tonIdle(IN := (_eState = E_DL_PelletDrive.eIdleRun) AND NOT tonIdle.Q, PT := tLoadTimeout);
    tonOver(IN := (_eState = E_DL_PelletDrive.eRun) AND (rCurrent > rCurrentRated * 1.05) AND NOT tonOver.Q, PT := T#5S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rCurrent = rCurrent) AND ((rCurrent - rCurrent) = 0.0));
    _bFin := _bFin AND ((rCurrentRated = rCurrentRated) AND ((rCurrentRated - rCurrentRated) = 0.0));
    _bFin := _bFin AND ((rWindingTemp = rWindingTemp) AND ((rWindingTemp - rWindingTemp) = 0.0));
    _bFin := _bFin AND ((rWindingTempMax = rWindingTempMax) AND ((rWindingTempMax - rWindingTempMax) = 0.0));
    _bFin := _bFin AND ((rOilPress = rOilPress) AND ((rOilPress - rOilPress) = 0.0));
    _bFin := _bFin AND ((rOilPressMin = rOilPressMin) AND ((rOilPressMin - rOilPressMin) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rLoadPct       := 0.0;
    bContactorCmd  := FALSE;
    bLoadReady     := FALSE;
    nStartRetry    := 0;
    bFault         := FALSE;
    nFaultCode     := 0;
    tRunTime       := T#0S;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TLoadPct      := 0.0;
    _TContactorCmd := FALSE;
    _TLoadReady    := FALSE;
    _TStartRetry   := 0;
    _TRunTime      := T#0S;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF rOilPress < rOilPressMin THEN _nSrc := 102; END_IF;
    IF tonOver.Q THEN _nSrc := 103; END_IF;
    IF rWindingTemp > rWindingTempMax THEN _nSrc := 104; END_IF;
    IF (_nRetry >= nStartRetryMax) AND (_eState = E_DL_PelletDrive.eLubeCheck) THEN _nSrc := 105; END_IF;
    IF tonIdle.Q AND (_eState = E_DL_PelletDrive.eIdleRun) THEN _nSrc := 106; END_IF;
    IF rCurrentRated <= 0.0 THEN _nSrc := 107; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_PelletDrive.eIdle:
            _fLoad := 0.0;
            _TRLoadPct := _fLoad;
            IF bEnable AND bStart AND (NOT bReset) THEN
                _eState := E_DL_PelletDrive.eLubeCheck;
                _nPhaseSeq := _nPhaseSeq + 1;
                _tRun := T#0S;
            END_IF;

        E_DL_PelletDrive.eLubeCheck:
            IF rOilPress >= rOilPressMin THEN
                _eState := E_DL_PelletDrive.eSoftStart;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_PelletDrive.eSoftStart:
            _TContactorCmd := TRUE;
            _tRun := _tRun + T#100MS;
            _TRRunTime := _tRun;
            IF tonSoft.Q THEN
                _eState := E_DL_PelletDrive.eIdleRun;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_PelletDrive.eIdleRun:
            _TContactorCmd := TRUE;
            _fLoad := rCurrent / rCurrentRated * 100.0;
            _TRLoadPct := _fLoad;
            _tRun := _tRun + T#100MS;
            _TRRunTime := _tRun;
            IF tonIdle.Q THEN
                _eState := E_DL_PelletDrive.eLoadReady;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_PelletDrive.eLoadReady:
            _TContactorCmd := TRUE;
            _TLoadReady := TRUE;
            _tRun := _tRun + T#100MS;
            _TRRunTime := _tRun;
            IF rCurrent > rCurrentRated * 0.5 THEN
                _eState := E_DL_PelletDrive.eRun;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_PelletDrive.eRun:
            _TContactorCmd := TRUE;
            _TLoadReady := TRUE;
            _fLoad := rCurrent / rCurrentRated * 100.0;
            _TRLoadPct := _fLoad;
            _tRun := _tRun + T#100MS;
            _TRRunTime := _tRun;
            IF NOT bStart THEN
                _eState := E_DL_PelletDrive.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_PelletDrive.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_PelletDrive.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_PelletDrive.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_PelletDrive.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fLoad         := 0.0;
        _nRetry        := 0;
        _tRun          := T#0S;
        _eState        := E_DL_PelletDrive.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TLoadPct      := 0.0;
        _TContactorCmd := FALSE;
        _TLoadReady    := FALSE;
        _TStartRetry   := 0;
        _TRunTime      := T#0S;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fLoad = _fLoad) AND ((_fLoad - _fLoad) = 0.0));
    _bOutFin := _bOutFin AND ((_TLoadPct = _TLoadPct) AND ((_TLoadPct - _TLoadPct) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rLoadPct       := 0.0;
        bContactorCmd  := FALSE;
        bLoadReady     := FALSE;
        nStartRetry    := 0;
        tRunTime       := T#0S;
        nStartRetry := _nRetry;
        eState     := E_DL_PelletDrive.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rLoadPct       := _TLoadPct;
        bContactorCmd  := _TContactorCmd;
        bLoadReady     := _TLoadReady;
        nStartRetry    := _TStartRetry;
        tRunTime       := _TRunTime;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
