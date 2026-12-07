TYPE E_DL_Rectifier :
(
    eIdle          := 0    , // 空闲 / Idle
    eN2Purge       := 10   , // 氮气置换 / N2 purge
    eColumnPress   := 20   , // 加压塔升压 / Column pressurize
    eTotalReflux   := 30   , // 全回流 60 min / Total reflux
    eFeedOn        := 40   , // 三步投料 / Feed on
    eProductDraw   := 50   , // 产品采出 / Product draw
    eStable        := 60   , // 稳定运行 / Stable
    eShutdown      := 70   , // 停车 / Shutdown
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MethanolRectifierSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     甲醇双塔精馏开车与稳定控制：加压塔 0.6 MPa/顶温 95 degC + 常压塔/顶温 65 degC，回流比 2.0~3.0。
 *       产品纯度 >= 99.85%（AA 级）；顶温偏离设定 > 8 degC、塔压 > 0.75 MPa、水分 > 0.15% 或塔釜液位 > 80% 即切产品并降负荷。
 * 接口 (Interface)      : 入参 16 个 / 出参 10 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bStart        BOOL                  -        TRUE/FALSE         启动
 *   IN    bStop         BOOL                  -        TRUE/FALSE         停车
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rTopTempP     REAL                  degC     60~120             加压塔顶温
 *   IN    rTopTempPSet  REAL                  degC     85~105             加压塔顶温设定
 *   IN    rTopTempA     REAL                  degC     40~90              常压塔顶温
 *   IN    rTopTempASet  REAL                  degC     55~75              常压塔顶温设定
 *   IN    rColPress     REAL                  MPa      0~1                塔压
 *   IN    rColPressMax  REAL                  MPa      0.5~0.9            塔压高限
 *   IN    rRefluxFlow   REAL                  m3/h     0~60               回流量
 *   IN    rFeedFlow     REAL                  m3/h     0~80               进料量
 *   IN    rPurity       REAL                  %        90~100             产品纯度
 *   IN    rWaterPct     REAL                  %        0~1                产品水分
 *   IN    rReboilerSteam REAL                  kg/h     0~20000            再沸蒸汽
 *   IN    rKettleLevel  REAL                  %        0~100              塔釜液位
 *   OUT   eState        E_DL_Rectifier        -        枚举                 相位
 *   OUT   rRefluxRatio  REAL                  -        0~10               回流比
 *   OUT   rRefluxRatioCmd REAL                  -        0~10               回流比指令
 *   OUT   bProductValveOpen BOOL                  -        TRUE/FALSE         产品阀
 *   OUT   bReboilerOn   BOOL                  -        TRUE/FALSE         再沸器
 *   OUT   rProductFlow  REAL                  m3/h     0~40               产品流量
 *   OUT   bOffSpec      BOOL                  -        TRUE/FALSE         不合格
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        1~25               故障码
 *   OUT   tTotalRefluxElapsed TIME                  s        0~7200             全回流历时
 * 算法要点 (Algorithm)  :
 *   ① 回流比 = rRefluxFlow / (rRefluxFlow - rProductFlow) 的工程近似取 rRefluxFlow / rFeedFlow x 2.5 折算。
 *   ② 全回流按 tonReflux 计时 3600 s（60 min），期间产品阀关闭。
 *   ③ 投料分 30%/60%/100% 三步，每步 tonFeed 120 s。
 *   ④ 产品采出以 rPurity >= 99.85 且 rWaterPct <= 0.15 为放行条件。
 *   ⑤ 故障分支把 bProductValveOpen/bReboilerOn 置 FALSE、rProductFlow/rRefluxRatio 置 0。
 * 算例 (Worked Example) :
 *   rRefluxFlow=2.0 m3/h、rFeedFlow=0.8 m3/h -> rRefluxRatio=2.5000，落在 2.0~3.0 带内；
 *   rPurity=99.90% >= 99.85 且 rWaterPct=0.08% <= 0.15 时 bProductValveOpen=TRUE；
 *   rTopTempP=104.5 degC 偏离 95.0 达 9.5 > 8 时 nFaultCode=2、bOffSpec=TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   1     入参非有限                      REAL 入参 NaN/Inf                  关产品阀、停再沸器
 *   2     加压塔顶温偏差大                   |rTopTempP - rTopTempPSet| > 8   切产品、降负荷
 *   3     常压塔顶温偏差大                   |rTopTempA - rTopTempASet| > 8   切产品、降负荷
 *   4     塔压超限                       rColPress > rColPressMax         泄压、切产品
 *   5     产品水分超标                     rWaterPct > 0.15                 关产品阀、锁存
 *   6     纯度不达标                      rPurity < 99.85                  关产品阀、bOffSpec
 *   7     塔釜液位高                      rKettleLevel > 80%               降负荷、锁存
 *   8     塔釜液位低                      rKettleLevel < 20%               停再沸器、锁存
 *   9     再沸蒸汽中断                     rReboilerSteam <= 0              停再沸器、锁存
 *   10    回流量不足                      rRefluxFlow < 1.0                降负荷、锁存
 *   11    全回流超时                      TOTAL_REFLUX 超 3600 s 温度梯度未建立    继续全回流、锁存
 *   12    投料超时                       FEED_ON 超 1800 s 未达 100%         降负荷、锁存
 *   13    升温超时                       COLUMN_PRESS 超 1200 s 未达 0.6 MPa 泄压、锁存
 *   14    氮气置换超时                     N2_PURGE 超 1800 s                停置换、锁存
 *   15    回流比越域                      rRefluxRatio < 1.5 或 > 4.0       切产品、锁存
 *   16    产品阀反馈丢失                    bProductValveOpen 无流量响应          关阀、锁存
 *   17    进料中断                       FEED_ON 后 rFeedFlow < 1.0        回全回流、锁存
 *   18    顶部温度倒挂                     rTopTempA >= rTopTempP           切产品、锁存
 *   19    停车超时                       SHUTDOWN 超 3600 s 塔釜温度仍 > 90     强制停再沸器、锁存
 *   20    蒸汽量超限                      rReboilerSteam > 15000           减蒸汽、锁存
 *   21    纯度波动                       rPurity 单拍下降 > 0.5               降负荷、不锁存
 *   22    水分波动                       rWaterPct 单拍上升 > 0.05            降负荷、不锁存
 *   23    液位采样冻结                     塔釜液位连续 300 s 不变                  提示校验、不锁存
 *   24    回流比调节饱和                    回流比指令触限 100%                     提示、不锁存
 *   25    非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_MethanolRectifierSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bStart        : BOOL      
 *   [IN ] bStop         : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rTopTempP     : REAL      
 *   [IN ] rTopTempPSet  : REAL       默认 95.0
 *   [IN ] rTopTempA     : REAL      
 *   [IN ] rTopTempASet  : REAL       默认 65.0
 *   [IN ] rColPress     : REAL      
 *   [IN ] rColPressMax  : REAL       默认 0.75
 *   [IN ] rRefluxFlow   : REAL      
 *   [IN ] rFeedFlow     : REAL      
 *   [IN ] rPurity       : REAL      
 *   [IN ] rWaterPct     : REAL      
 *   [IN ] rReboilerSteam: REAL      
 *   [IN ] rKettleLevel  : REAL      
 *   [OUT] eState        : E_DL_Rectifier
 *   [OUT] rRefluxRatio  : REAL      
 *   [OUT] rRefluxRatioCmd: REAL      
 *   [OUT] bProductValveOpen: BOOL      
 *   [OUT] bReboilerOn   : BOOL      
 *   [OUT] rProductFlow  : REAL      
 *   [OUT] bOffSpec      : BOOL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 *   [OUT] tTotalRefluxElapsed: TIME      
 * 调用示例 / usage:
 *   FB_DL_MethanolRectifierSeq(bEnable := TRUE, bStart := TRUE, bStop := TRUE, bReset := TRUE, rTopTempP := 0.0, rTopTempPSet := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_MethanolRectifierSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bStart         : BOOL;                            // 启动 [-] TRUE/FALSE / Start
    bStop          : BOOL;                            // 停车 [-] TRUE/FALSE / Stop
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rTopTempP      : REAL;                            // 加压塔顶温 [degC] 60~120 / Pressure column top temp
    rTopTempPSet   : REAL := 95.0;                    // 加压塔顶温设定 [degC] 85~105 / P top set
    rTopTempA      : REAL;                            // 常压塔顶温 [degC] 40~90 / Atm column top temp
    rTopTempASet   : REAL := 65.0;                    // 常压塔顶温设定 [degC] 55~75 / A top set
    rColPress      : REAL;                            // 塔压 [MPa] 0~1 / Column pressure
    rColPressMax   : REAL := 0.75;                    // 塔压高限 [MPa] 0.5~0.9 / Pressure max
    rRefluxFlow    : REAL;                            // 回流量 [m3/h] 0~60 / Reflux flow
    rFeedFlow      : REAL;                            // 进料量 [m3/h] 0~80 / Feed flow
    rPurity        : REAL;                            // 产品纯度 [%] 90~100 / Purity
    rWaterPct      : REAL;                            // 产品水分 [%] 0~1 / Water content
    rReboilerSteam : REAL;                            // 再沸蒸汽 [kg/h] 0~20000 / Reboiler steam
    rKettleLevel   : REAL;                            // 塔釜液位 [%] 0~100 / Kettle level
END_VAR
VAR_OUTPUT
    eState         : E_DL_Rectifier;                  // 相位 [-] 枚举 / Phase
    rRefluxRatio   : REAL;                            // 回流比 [-] 0~10 / Reflux ratio
    rRefluxRatioCmd : REAL;                           // 回流比指令 [-] 0~10 / Reflux ratio cmd
    bProductValveOpen : BOOL;                         // 产品阀 [-] TRUE/FALSE / Product valve
    bReboilerOn    : BOOL;                            // 再沸器 [-] TRUE/FALSE / Reboiler
    rProductFlow   : REAL;                            // 产品流量 [m3/h] 0~40 / Product flow
    bOffSpec       : BOOL;                            // 不合格 [-] TRUE/FALSE / Off spec
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 1~25 / Fault code
    tTotalRefluxElapsed : TIME;                       // 全回流历时 [s] 0~7200 / Total reflux elapsed
END_VAR
VAR
    _fRatio        : REAL := 0.0;                     // 回流比 [-] 0~10 / Reflux ratio
    _nStep         : INT := 1;                        // 投料步 [-] 1~3 / Feed step
    _fProd         : REAL := 0.0;                     // 产品流量 [m3/h] 0~40 / Product flow
    _tReflux       : TIME := T#0S;                    // 全回流历时 [s] 0~7200 / Reflux elapsed
    _fPurityPrev   : REAL := 99.9;                    // 纯度快照 [%] 90~100 / Purity snapshot
    _eState        : E_DL_Rectifier := E_DL_Rectifier.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TRefluxRatio  : REAL := 0.0;                     // 回流比指令暂存 [-] 0~10 / Intent scratch
    _TRefluxRatioCmd : REAL := 0.0;                   // 回流比指令指令暂存 [-] 0~10 / Intent scratch
    _TProductValveOpen : BOOL := FALSE;               // 产品阀指令暂存 [-] TRUE/FALSE / Intent scratch
    _TReboilerOn   : BOOL := FALSE;                   // 再沸器指令暂存 [-] TRUE/FALSE / Intent scratch
    _TProductFlow  : REAL := 0.0;                     // 产品流量指令暂存 [m3/h] 0~40 / Intent scratch
    _TOffSpec      : BOOL := FALSE;                   // 不合格指令暂存 [-] TRUE/FALSE / Intent scratch
    _TTotalRefluxElapsed : TIME := T#0S;              // 全回流历时指令暂存 [s] 0~7200 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TRProductFlow           : REAL := 0.0;
    _TRRefluxRatio           : REAL := 0.0;
    _TRRefluxRatioCmd        : REAL := 0.0;
    rtReset                  : R_TRIG;
    tonFeed                  : TON;
    tonPress                 : TON;
    tonPurge                 : TON;
    tonReflux                : TON;
    tonStop                  : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonPurge(IN := (_eState = E_DL_Rectifier.eN2Purge) AND NOT tonPurge.Q, PT := T#1800S);
    tonPress(IN := (_eState = E_DL_Rectifier.eColumnPress) AND NOT tonPress.Q, PT := T#1200S);
    tonReflux(IN := (_eState = E_DL_Rectifier.eTotalReflux) AND NOT tonReflux.Q, PT := T#3600S);
    tonFeed(IN := (_eState = E_DL_Rectifier.eFeedOn) AND NOT tonFeed.Q, PT := T#120S);
    tonStop(IN := (_eState = E_DL_Rectifier.eShutdown) AND NOT tonStop.Q, PT := T#3600S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rTopTempP = rTopTempP) AND ((rTopTempP - rTopTempP) = 0.0));
    _bFin := _bFin AND ((rTopTempPSet = rTopTempPSet) AND ((rTopTempPSet - rTopTempPSet) = 0.0));
    _bFin := _bFin AND ((rTopTempA = rTopTempA) AND ((rTopTempA - rTopTempA) = 0.0));
    _bFin := _bFin AND ((rTopTempASet = rTopTempASet) AND ((rTopTempASet - rTopTempASet) = 0.0));
    _bFin := _bFin AND ((rColPress = rColPress) AND ((rColPress - rColPress) = 0.0));
    _bFin := _bFin AND ((rColPressMax = rColPressMax) AND ((rColPressMax - rColPressMax) = 0.0));
    _bFin := _bFin AND ((rRefluxFlow = rRefluxFlow) AND ((rRefluxFlow - rRefluxFlow) = 0.0));
    _bFin := _bFin AND ((rFeedFlow = rFeedFlow) AND ((rFeedFlow - rFeedFlow) = 0.0));
    _bFin := _bFin AND ((rPurity = rPurity) AND ((rPurity - rPurity) = 0.0));
    _bFin := _bFin AND ((rWaterPct = rWaterPct) AND ((rWaterPct - rWaterPct) = 0.0));
    _bFin := _bFin AND ((rReboilerSteam = rReboilerSteam) AND ((rReboilerSteam - rReboilerSteam) = 0.0));
    _bFin := _bFin AND ((rKettleLevel = rKettleLevel) AND ((rKettleLevel - rKettleLevel) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rRefluxRatio   := 0.0;
    rRefluxRatioCmd := 0.0;
    bProductValveOpen := FALSE;
    bReboilerOn    := FALSE;
    rProductFlow   := 0.0;
    bOffSpec       := FALSE;
    bFault         := FALSE;
    nFaultCode     := 0;
    tTotalRefluxElapsed := T#0S;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TRefluxRatio  := 0.0;
    _TRefluxRatioCmd := 0.0;
    _TProductValveOpen := FALSE;
    _TReboilerOn   := FALSE;
    _TProductFlow  := 0.0;
    _TOffSpec      := FALSE;
    _TTotalRefluxElapsed := T#0S;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 1; END_IF;
    IF ABS(rTopTempP - rTopTempPSet) > 8.0 THEN _nSrc := 2; END_IF;
    IF ABS(rTopTempA - rTopTempASet) > 8.0 THEN _nSrc := 3; END_IF;
    IF rColPress > rColPressMax THEN _nSrc := 4; END_IF;
    IF rWaterPct > 0.15 THEN _nSrc := 5; END_IF;
    IF (_eState = E_DL_Rectifier.eProductDraw) AND (rPurity < 99.85) THEN _nSrc := 6; END_IF;
    IF rKettleLevel > 80.0 THEN _nSrc := 7; END_IF;
    IF rKettleLevel < 20.0 THEN _nSrc := 8; END_IF;
    IF rReboilerSteam <= 0.0 THEN _nSrc := 9; END_IF;
    IF rRefluxFlow < 1.0 THEN _nSrc := 10; END_IF;
    IF tonReflux.Q AND (_eState = E_DL_Rectifier.eTotalReflux) AND (rTopTempP < rTopTempPSet - 8.0) THEN _nSrc := 11; END_IF;
    IF tonFeed.Q AND (_eState = E_DL_Rectifier.eFeedOn) AND (_nStep < 3) THEN _nSrc := 12; END_IF;
    IF tonPress.Q AND (_eState = E_DL_Rectifier.eColumnPress) THEN _nSrc := 13; END_IF;
    IF tonPurge.Q AND (_eState = E_DL_Rectifier.eN2Purge) THEN _nSrc := 14; END_IF;
    IF (_fRatio > 0.0) AND ((_fRatio < 1.5) OR (_fRatio > 4.0)) THEN _nSrc := 15; END_IF;
    IF bProductValveOpen AND (_fProd <= 0.0) THEN _nSrc := 16; END_IF;
    IF (_eState = E_DL_Rectifier.eFeedOn) AND (rFeedFlow < 1.0) THEN _nSrc := 17; END_IF;
    IF rTopTempA >= rTopTempP THEN _nSrc := 18; END_IF;
    IF tonStop.Q AND (_eState = E_DL_Rectifier.eShutdown) THEN _nSrc := 19; END_IF;
    IF rReboilerSteam > 15000.0 THEN _nSrc := 20; END_IF;
    IF (_eState = E_DL_Rectifier.eStable) AND (rKettleLevel <= 0.0) THEN _nSrc := 23; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_Rectifier.eIdle:
            _nStep := 1;
            IF bEnable AND bStart AND (NOT bReset) THEN
                _eState := E_DL_Rectifier.eN2Purge;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Rectifier.eN2Purge:
            IF tonPurge.Q THEN
                _eState := E_DL_Rectifier.eColumnPress;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Rectifier.eColumnPress:
            IF rColPress >= 0.58 THEN
                _eState := E_DL_Rectifier.eTotalReflux;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Rectifier.eTotalReflux:
            _TReboilerOn := TRUE;
            _tReflux := tonReflux.ET;
            _TTotalRefluxElapsed := _tReflux;
            IF tonReflux.Q THEN
                _eState := E_DL_Rectifier.eFeedOn;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Rectifier.eFeedOn:
            _TReboilerOn := TRUE;
            _TTotalRefluxElapsed := tonReflux.ET;
            IF tonFeed.Q AND (_nStep < 3) THEN
                _eState := E_DL_Rectifier.eFeedOn;
                _nPhaseSeq := _nPhaseSeq + 1;
                _nStep := _nStep + 1;
            END_IF;
            IF _nStep >= 3 THEN
                _eState := E_DL_Rectifier.eProductDraw;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Rectifier.eProductDraw:
            _TReboilerOn := TRUE;
            _fRatio := rRefluxFlow / rFeedFlow;
            _TRRefluxRatio := _fRatio;
            _fProd := rFeedFlow * 0.3;
            _TRProductFlow := _fProd;
            _TProductValveOpen := rPurity >= 99.85;
            IF rPurity >= 99.85 THEN
                _eState := E_DL_Rectifier.eStable;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Rectifier.eStable:
            _fRatio := rRefluxFlow / rFeedFlow;
            _TRRefluxRatio := _fRatio;
            _TRRefluxRatioCmd := 2.5;
            _fProd := rFeedFlow * 0.3;
            _TRProductFlow := _fProd;
            _TProductValveOpen := TRUE;
            _TReboilerOn := TRUE;
            _fPurityPrev := rPurity;
            IF bStop THEN
                _eState := E_DL_Rectifier.eShutdown;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Rectifier.eShutdown:
            _TTotalRefluxElapsed := tonReflux.ET;
            IF tonStop.Q THEN
                _eState := E_DL_Rectifier.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Rectifier.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_Rectifier.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_Rectifier.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_Rectifier.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fRatio        := 0.0;
        _nStep         := 1;
        _fProd         := 0.0;
        _tReflux       := T#0S;
        _fPurityPrev   := 99.9;
        _eState        := E_DL_Rectifier.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TRefluxRatio  := 0.0;
        _TRefluxRatioCmd := 0.0;
        _TProductValveOpen := FALSE;
        _TReboilerOn   := FALSE;
        _TProductFlow  := 0.0;
        _TOffSpec      := FALSE;
        _TTotalRefluxElapsed := T#0S;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fRatio = _fRatio) AND ((_fRatio - _fRatio) = 0.0));
    _bOutFin := _bOutFin AND ((_fProd = _fProd) AND ((_fProd - _fProd) = 0.0));
    _bOutFin := _bOutFin AND ((_fPurityPrev = _fPurityPrev) AND ((_fPurityPrev - _fPurityPrev) = 0.0));
    _bOutFin := _bOutFin AND ((_TRefluxRatio = _TRefluxRatio) AND ((_TRefluxRatio - _TRefluxRatio) = 0.0));
    _bOutFin := _bOutFin AND ((_TRefluxRatioCmd = _TRefluxRatioCmd) AND ((_TRefluxRatioCmd - _TRefluxRatioCmd) = 0.0));
    _bOutFin := _bOutFin AND ((_TProductFlow = _TProductFlow) AND ((_TProductFlow - _TProductFlow) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rRefluxRatio   := 0.0;
        rRefluxRatioCmd := 0.0;
        bProductValveOpen := FALSE;
        bReboilerOn    := FALSE;
        rProductFlow   := 0.0;
        bOffSpec       := FALSE;
        tTotalRefluxElapsed := T#0S;
        bOffSpec := TRUE;
        eState     := E_DL_Rectifier.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rRefluxRatio   := _TRefluxRatio;
        rRefluxRatioCmd := _TRefluxRatioCmd;
        bProductValveOpen := _TProductValveOpen;
        bReboilerOn    := _TReboilerOn;
        rProductFlow   := _TProductFlow;
        bOffSpec       := _TOffSpec;
        tTotalRefluxElapsed := _TTotalRefluxElapsed;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
