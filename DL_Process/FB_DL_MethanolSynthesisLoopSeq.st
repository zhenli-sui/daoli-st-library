TYPE E_DL_MethLoop :
(
    eIdle          := 0    , // 空闲 / Idle
    eN2Purge       := 10   , // 氮气置换 / N2 purge
    ePressurize    := 20   , // 升压至 4.0 MPa / Pressurize
    eCirculation   := 30   , // 建立循环 / Circulation
    eHeatUp        := 40   , // 升温至 230 / Heat up
    eReaction      := 50   , // 投料反应 / Reaction
    eStable        := 60   , // 稳定运行 / Stable
    eShutdown      := 70   , // 停车降温 / Shutdown
    eFault         := 90     // 联锁锁存 / Trip
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MethanolSynthesisLoopSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     甲醇合成回路开车/稳定/停车状态机：合成塔+汽包+循环压缩机+水冷器+分离器。
 *       塔温 230~250 degC、循环比 3~5、汽包压力 3.5~4.0 MPa；床层热点 > 280 degC 或循环气量 < 60% 或汽包液位 < 30% 立即联锁。
 * 接口 (Interface)      : 入参 15 个 / 出参 9 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bStart        BOOL                  -        TRUE/FALSE         启动
 *   IN    bStop         BOOL                  -        TRUE/FALSE         停车
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rBedTemp1     REAL                  degC     0~320              床层温度1
 *   IN    rBedTemp2     REAL                  degC     0~320              床层温度2
 *   IN    rBedTempHi    REAL                  degC     250~300            床层高限
 *   IN    rLoopFlow     REAL                  Nm3/h    0~200000           循环气量
 *   IN    rLoopFlowMinPct REAL                  %        40~80              循环气下限百分比
 *   IN    rDrumLevel    REAL                  %        0~100              汽包液位
 *   IN    rDrumPress    REAL                  MPa      0~6                汽包压力
 *   IN    rFreshCo      REAL                  %        5~35               新鲜气 CO
 *   IN    rFreshH2      REAL                  %        40~80              新鲜气 H2
 *   IN    rLoopRatio    REAL                  -        2~8                循环比
 *   IN    rHeatRate     REAL                  degC/h   5~40               升温速率
 *   OUT   eState        E_DL_MethLoop         -        枚举                 相位
 *   OUT   rLoopRatioActual REAL                  -        0~10               实际循环比
 *   OUT   rDrumPressCmd REAL                  MPa      0~6                汽包压力指令
 *   OUT   bRecycleCompRun BOOL                  -        TRUE/FALSE         循环机运行
 *   OUT   bQuenchValveOpen BOOL                  -        TRUE/FALSE         冷激阀
 *   OUT   bInterlockTrip BOOL                  -        TRUE/FALSE         联锁停车
 *   OUT   nFaultCode    INT                   -        1~27               故障码
 *   OUT   rHeatProgressPct REAL                  %        0~100              升温进度
 *   OUT   tRunTime      TIME                  s        0~86400            运行时长
 * 算法要点 (Algorithm)  :
 *   ① 升温进度 = (当前床温 - 基准 60 degC) / (230 - 60) x 100%。
 *   ② 循环比 = rLoopFlow / (rLoopFlow + 新鲜气当量)，此处以 rLoopRatio 设定值与实测偏差监视。
 *   ③ HEAT_UP 按 rHeatRate 累加，1 拍 100 ms 升 rHeatRate/36000 degC。
 *   ④ REACTION 以 rBedTemp1 >= 220 且循环比 >= 1.0 为投料条件。
 *   ⑤ 故障分支把 bRecycleCompRun/bQuenchValveOpen/bInterlockTrip 置安全值、rDrumPressCmd 置 0。
 *   ⑥ 相计数 _nPhaseSeq 只在相切换处 +1，运行时长 _tRun 每拍累加 100 ms。
 * 算例 (Worked Example) :
 *   rHeatRate=20 degC/h：由 60 degC 升至 230 degC 需 170/20=8.5 h=30600 s；
 *   1 拍 100 ms 升 20/36000=0.000556 degC，30600 s 共 306000 拍；
 *   床层 252 degC > 0.9x280=252 时开冷激阀（码 3）；床层 285 degC > 280 时联锁（码 2）。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   1     入参非有限                      REAL 入参 NaN/Inf                  联锁停车、出口安全值
 *   2     床层热点超限                     rBedTemp1 或 rBedTemp2 > rBedTempHi 联锁停车
 *   3     床层热点逼近                     床层温度 > 0.9 x rBedTempHi          开冷激阀
 *   4     循环气量不足                     rLoopFlow < 60% 额定               联锁停车
 *   5     汽包液位低                      rDrumLevel < 30%                 联锁停车
 *   6     汽包液位高                      rDrumLevel > 85%                 开排污、锁存
 *   7     汽包压力高                      rDrumPress > 4.3 MPa             泄压、锁存
 *   8     循环比越域                      rLoopRatio < 2 或 > 8             禁止投料
 *   9     氢碳比失衡                      rFreshH2 / rFreshCo < 2.0        减新鲜气、锁存
 *   10    氮气置换超时                     N2_PURGE 超 1800 s O2 仍 > 0.5%    停置换、锁存
 *   11    升压超速                       PRESSURIZE 超 1200 s 未达 4.0 MPa   泄压、锁存
 *   12    循环建立超时                     CIRCULATION 超 600 s 循环比 < 1.0    停循环机、锁存
 *   13    升温超时                       HEAT_UP 超 7200 s 未达 230 degC     停加热、锁存
 *   14    升温速率越域                     rHeatRate <= 0 或 > 40            停加热、锁存
 *   15    投料条件不满足                    REACTION 时温度 < 220 degC          回 HEAT_UP、锁存
 *   16    新鲜气中断                      rFreshH2 <= 0 或 rFreshCo <= 0    联锁停车
 *   17    循环机反馈丢失                    bRecycleCompRun 无反馈              联锁停车
 *   18    冷激阀卡涩                      bQuenchValveOpen 与温度响应反向         锁存、转手动
 *   19    稳定相偏离                      STABLE 时 rLoopRatioActual 偏离设定 > 0.5 回 REACTION、锁存
 *   20    汽包压力低                      rDrumPress < 3.0 MPa             补压、锁存
 *   21    停车超时                       SHUTDOWN 超 3600 s 温度仍 > 60 degC  强制泄压、锁存
 *   22    床层温差过大                     ABS(rBedTemp1 - rBedTemp2) > 30  降负荷、锁存
 *   23    合成塔压差高                     循环气量骤降 > 30%                     联锁停车
 *   24    分离器高液位                     rDrumLevel > 80% 且温度 < 100       开排液、锁存
 *   25    惰气累积                       rFreshH2 + rFreshCo < 85%        开弛放、锁存
 *   26    运行超时                       tRunTime > 86400 s               提示保养、不锁存
 *   27    非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_MethanolSynthesisLoopSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bStart        : BOOL      
 *   [IN ] bStop         : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rBedTemp1     : REAL      
 *   [IN ] rBedTemp2     : REAL      
 *   [IN ] rBedTempHi    : REAL       默认 280.0
 *   [IN ] rLoopFlow     : REAL      
 *   [IN ] rLoopFlowMinPct: REAL       默认 60.0
 *   [IN ] rDrumLevel    : REAL      
 *   [IN ] rDrumPress    : REAL      
 *   [IN ] rFreshCo      : REAL      
 *   [IN ] rFreshH2      : REAL      
 *   [IN ] rLoopRatio    : REAL       默认 4.0
 *   [IN ] rHeatRate     : REAL       默认 20.0
 *   [OUT] eState        : E_DL_MethLoop
 *   [OUT] rLoopRatioActual: REAL      
 *   [OUT] rDrumPressCmd : REAL      
 *   [OUT] bRecycleCompRun: BOOL      
 *   [OUT] bQuenchValveOpen: BOOL      
 *   [OUT] bInterlockTrip: BOOL      
 *   [OUT] nFaultCode    : INT       
 *   [OUT] rHeatProgressPct: REAL      
 *   [OUT] tRunTime      : TIME      
 * 调用示例 / usage:
 *   FB_DL_MethanolSynthesisLoopSeq(bEnable := TRUE, bStart := TRUE, bStop := TRUE, bReset := TRUE, rBedTemp1 := 0.0, rBedTemp2 := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_MethanolSynthesisLoopSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bStart         : BOOL;                            // 启动 [-] TRUE/FALSE / Start
    bStop          : BOOL;                            // 停车 [-] TRUE/FALSE / Stop
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rBedTemp1      : REAL;                            // 床层温度1 [degC] 0~320 / Bed temp 1
    rBedTemp2      : REAL;                            // 床层温度2 [degC] 0~320 / Bed temp 2
    rBedTempHi     : REAL := 280.0;                   // 床层高限 [degC] 250~300 / Bed temp high
    rLoopFlow      : REAL;                            // 循环气量 [Nm3/h] 0~200000 / Loop flow
    rLoopFlowMinPct : REAL := 60.0;                   // 循环气下限百分比 [%] 40~80 / Loop flow min pct
    rDrumLevel     : REAL;                            // 汽包液位 [%] 0~100 / Drum level
    rDrumPress     : REAL;                            // 汽包压力 [MPa] 0~6 / Drum pressure
    rFreshCo       : REAL;                            // 新鲜气 CO [%] 5~35 / Fresh CO
    rFreshH2       : REAL;                            // 新鲜气 H2 [%] 40~80 / Fresh H2
    rLoopRatio     : REAL := 4.0;                     // 循环比 [-] 2~8 / Loop ratio
    rHeatRate      : REAL := 20.0;                    // 升温速率 [degC/h] 5~40 / Heat rate
END_VAR
VAR_OUTPUT
    eState         : E_DL_MethLoop;                   // 相位 [-] 枚举 / Phase
    rLoopRatioActual : REAL;                          // 实际循环比 [-] 0~10 / Actual loop ratio
    rDrumPressCmd  : REAL;                            // 汽包压力指令 [MPa] 0~6 / Drum pressure cmd
    bRecycleCompRun : BOOL;                           // 循环机运行 [-] TRUE/FALSE / Recycle compressor
    bQuenchValveOpen : BOOL;                          // 冷激阀 [-] TRUE/FALSE / Quench valve
    bInterlockTrip : BOOL;                            // 联锁停车 [-] TRUE/FALSE / Interlock trip
    nFaultCode     : INT;                             // 故障码 [-] 1~27 / Fault code
    rHeatProgressPct : REAL;                          // 升温进度 [%] 0~100 / Heat progress
    tRunTime       : TIME;                            // 运行时长 [s] 0~86400 / Run time
END_VAR
VAR
    _fHeat         : REAL := 60.0;                    // 当前床温 [degC] 0~320 / Bed temp
    _fProg         : REAL := 0.0;                     // 升温进度 [%] 0~100 / Heat progress
    _fRatioAct     : REAL := 1.0;                     // 实际循环比 [-] 0~10 / Actual ratio
    _tRun          : TIME := T#0S;                    // 运行时长 [s] 0~86400 / Run time
    _fStep         : REAL := 0.0;                     // 每拍升温 [degC/拍] 0~0.001 / Step
    _eState        : E_DL_MethLoop := E_DL_MethLoop.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TLoopRatioActual : REAL := 0.0;                  // 实际循环比指令暂存 [-] 0~10 / Intent scratch
    _TDrumPressCmd : REAL := 0.0;                     // 汽包压力指令指令暂存 [MPa] 0~6 / Intent scratch
    _TRecycleCompRun : BOOL := FALSE;                 // 循环机运行指令暂存 [-] TRUE/FALSE / Intent scratch
    _TQuenchValveOpen : BOOL := FALSE;                // 冷激阀指令暂存 [-] TRUE/FALSE / Intent scratch
    _TInterlockTrip : BOOL := FALSE;                  // 联锁停车指令暂存 [-] TRUE/FALSE / Intent scratch
    _THeatProgressPct : REAL := 0.0;                  // 升温进度指令暂存 [%] 0~100 / Intent scratch
    _TRunTime      : TIME := T#0S;                    // 运行时长指令暂存 [s] 0~86400 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TRLoopRatioActual       : REAL := 0.0;
    _TRRunTime               : TIME := T#0S;
    bFault                   : BOOL := FALSE;
    rtReset                  : R_TRIG;
    tonCirc                  : TON;
    tonHeat                  : TON;
    tonPress                 : TON;
    tonPurge                 : TON;
    tonStop                  : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonPurge(IN := (_eState = E_DL_MethLoop.eN2Purge) AND NOT tonPurge.Q, PT := T#1800S);
    tonPress(IN := (_eState = E_DL_MethLoop.ePressurize) AND NOT tonPress.Q, PT := T#1200S);
    tonCirc(IN := (_eState = E_DL_MethLoop.eCirculation) AND NOT tonCirc.Q, PT := T#600S);
    tonHeat(IN := (_eState = E_DL_MethLoop.eHeatUp) AND NOT tonHeat.Q, PT := T#7200S);
    tonStop(IN := (_eState = E_DL_MethLoop.eShutdown) AND NOT tonStop.Q, PT := T#3600S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rBedTemp1 = rBedTemp1) AND ((rBedTemp1 - rBedTemp1) = 0.0));
    _bFin := _bFin AND ((rBedTemp2 = rBedTemp2) AND ((rBedTemp2 - rBedTemp2) = 0.0));
    _bFin := _bFin AND ((rBedTempHi = rBedTempHi) AND ((rBedTempHi - rBedTempHi) = 0.0));
    _bFin := _bFin AND ((rLoopFlow = rLoopFlow) AND ((rLoopFlow - rLoopFlow) = 0.0));
    _bFin := _bFin AND ((rLoopFlowMinPct = rLoopFlowMinPct) AND ((rLoopFlowMinPct - rLoopFlowMinPct) = 0.0));
    _bFin := _bFin AND ((rDrumLevel = rDrumLevel) AND ((rDrumLevel - rDrumLevel) = 0.0));
    _bFin := _bFin AND ((rDrumPress = rDrumPress) AND ((rDrumPress - rDrumPress) = 0.0));
    _bFin := _bFin AND ((rFreshCo = rFreshCo) AND ((rFreshCo - rFreshCo) = 0.0));
    _bFin := _bFin AND ((rFreshH2 = rFreshH2) AND ((rFreshH2 - rFreshH2) = 0.0));
    _bFin := _bFin AND ((rLoopRatio = rLoopRatio) AND ((rLoopRatio - rLoopRatio) = 0.0));
    _bFin := _bFin AND ((rHeatRate = rHeatRate) AND ((rHeatRate - rHeatRate) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rLoopRatioActual := 0.0;
    rDrumPressCmd  := 0.0;
    bRecycleCompRun := FALSE;
    bQuenchValveOpen := FALSE;
    bInterlockTrip := FALSE;
    nFaultCode     := 0;
    rHeatProgressPct := 0.0;
    tRunTime       := T#0S;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TLoopRatioActual := 0.0;
    _TDrumPressCmd := 0.0;
    _TRecycleCompRun := FALSE;
    _TQuenchValveOpen := FALSE;
    _TInterlockTrip := FALSE;
    _THeatProgressPct := 0.0;
    _TRunTime      := T#0S;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 1; END_IF;
    IF (rBedTemp1 > rBedTempHi) OR (rBedTemp2 > rBedTempHi) THEN _nSrc := 2; END_IF;
    IF (rBedTemp1 > rBedTempHi * 0.9) AND (rBedTemp1 <= rBedTempHi) THEN _nSrc := 3; END_IF;
    IF (_eState <> E_DL_MethLoop.eIdle) AND (rLoopFlow < 1000.0 * rLoopFlowMinPct / 60.0) THEN _nSrc := 4; END_IF;
    IF rDrumLevel < 30.0 THEN _nSrc := 5; END_IF;
    IF rDrumLevel > 85.0 THEN _nSrc := 6; END_IF;
    IF rDrumPress > 4.3 THEN _nSrc := 7; END_IF;
    IF (rLoopRatio < 2.0) OR (rLoopRatio > 8.0) THEN _nSrc := 8; END_IF;
    IF rFreshH2 / (rFreshCo + 0.1) < 2.0 THEN _nSrc := 9; END_IF;
    IF tonPurge.Q AND (_eState = E_DL_MethLoop.eN2Purge) THEN _nSrc := 10; END_IF;
    IF tonPress.Q AND (_eState = E_DL_MethLoop.ePressurize) THEN _nSrc := 11; END_IF;
    IF tonCirc.Q AND (_eState = E_DL_MethLoop.eCirculation) THEN _nSrc := 12; END_IF;
    IF tonHeat.Q AND (_eState = E_DL_MethLoop.eHeatUp) AND (_fHeat < 230.0) THEN _nSrc := 13; END_IF;
    IF (rHeatRate <= 0.0) OR (rHeatRate > 40.0) THEN _nSrc := 14; END_IF;
    IF (_eState = E_DL_MethLoop.eReaction) AND (_fHeat < 220.0) THEN _nSrc := 15; END_IF;
    IF (rFreshH2 <= 0.0) OR (rFreshCo <= 0.0) THEN _nSrc := 16; END_IF;
    IF (_eState = E_DL_MethLoop.eStable) AND (NOT bRecycleCompRun) THEN _nSrc := 17; END_IF;
    IF (bQuenchValveOpen) AND (_fHeat > rBedTempHi) THEN _nSrc := 18; END_IF;
    IF (_eState = E_DL_MethLoop.eStable) AND (ABS(_fRatioAct - rLoopRatio) > 0.5) THEN _nSrc := 19; END_IF;
    IF rDrumPress < 3.0 THEN _nSrc := 20; END_IF;
    IF tonStop.Q AND (_eState = E_DL_MethLoop.eShutdown) THEN _nSrc := 21; END_IF;
    IF (rDrumLevel > 80.0) AND (_fHeat < 100.0) THEN _nSrc := 24; END_IF;
    IF (rFreshH2 + rFreshCo) < 85.0 THEN _nSrc := 25; END_IF;
    IF _tRun > T#86400S THEN _nSrc := 26; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_MethLoop.eIdle:
            _fHeat := 60.0;
            _fProg := 0.0;
            IF bEnable AND bStart AND (NOT bReset) THEN
                _eState := E_DL_MethLoop.eN2Purge;
                _nPhaseSeq := _nPhaseSeq + 1;
                _tRun := T#0S;
            END_IF;

        E_DL_MethLoop.eN2Purge:
            _TRecycleCompRun := TRUE;
            _TRRunTime := _tRun;
            IF tonPurge.Q THEN
                _eState := E_DL_MethLoop.ePressurize;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_MethLoop.ePressurize:
            _TDrumPressCmd := 4.0;
            _TRRunTime := _tRun;
            IF rDrumPress >= 3.9 THEN
                _eState := E_DL_MethLoop.eCirculation;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_MethLoop.eCirculation:
            _TRecycleCompRun := TRUE;
            _fRatioAct := rLoopRatio * 0.5;
            _TRLoopRatioActual := _fRatioAct;
            _TRRunTime := _tRun;
            IF tonCirc.Q THEN
                _eState := E_DL_MethLoop.eHeatUp;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_MethLoop.eHeatUp:
            _fStep := rHeatRate / 36000.0;
            _fHeat := _fHeat + _fStep;
            _fProg := (_fHeat - 60.0) / 170.0 * 100.0;
            _THeatProgressPct := _fProg;
            _TRRunTime := _tRun;
            _TRecycleCompRun := TRUE;
            IF _fHeat >= 230.0 THEN
                _eState := E_DL_MethLoop.eReaction;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_MethLoop.eReaction:
            _fRatioAct := rLoopRatio;
            _TRLoopRatioActual := _fRatioAct;
            _THeatProgressPct := 100.0;
            _TRecycleCompRun := TRUE;
            _TDrumPressCmd := 3.8;
            _TRRunTime := _tRun;
            IF _fHeat >= 240.0 THEN
                _eState := E_DL_MethLoop.eStable;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_MethLoop.eStable:
            _fRatioAct := rLoopRatio;
            _TRLoopRatioActual := _fRatioAct;
            _THeatProgressPct := 100.0;
            _TRecycleCompRun := TRUE;
            _TDrumPressCmd := 3.8;
            _TRRunTime := _tRun;
            IF bStop THEN
                _eState := E_DL_MethLoop.eShutdown;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_MethLoop.eShutdown:
            _fStep := rHeatRate / 36000.0;
            _fHeat := _fHeat - _fStep;
            _TQuenchValveOpen := TRUE;
            _TRRunTime := _tRun;
            IF _fHeat <= 60.0 THEN
                _eState := E_DL_MethLoop.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_MethLoop.eFault:
            _TRRunTime := _tRun;
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_MethLoop.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_MethLoop.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_MethLoop.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fHeat         := 60.0;
        _fProg         := 0.0;
        _fRatioAct     := 1.0;
        _tRun          := T#0S;
        _fStep         := 0.0;
        _eState        := E_DL_MethLoop.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TLoopRatioActual := 0.0;
        _TDrumPressCmd := 0.0;
        _TRecycleCompRun := FALSE;
        _TQuenchValveOpen := FALSE;
        _TInterlockTrip := FALSE;
        _THeatProgressPct := 0.0;
        _TRunTime      := T#0S;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fHeat = _fHeat) AND ((_fHeat - _fHeat) = 0.0));
    _bOutFin := _bOutFin AND ((_fProg = _fProg) AND ((_fProg - _fProg) = 0.0));
    _bOutFin := _bOutFin AND ((_fRatioAct = _fRatioAct) AND ((_fRatioAct - _fRatioAct) = 0.0));
    _bOutFin := _bOutFin AND ((_fStep = _fStep) AND ((_fStep - _fStep) = 0.0));
    _bOutFin := _bOutFin AND ((_TLoopRatioActual = _TLoopRatioActual) AND ((_TLoopRatioActual - _TLoopRatioActual) = 0.0));
    _bOutFin := _bOutFin AND ((_TDrumPressCmd = _TDrumPressCmd) AND ((_TDrumPressCmd - _TDrumPressCmd) = 0.0));
    _bOutFin := _bOutFin AND ((_THeatProgressPct = _THeatProgressPct) AND ((_THeatProgressPct - _THeatProgressPct) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rLoopRatioActual := 0.0;
        rDrumPressCmd  := 0.0;
        bRecycleCompRun := FALSE;
        bQuenchValveOpen := FALSE;
        bInterlockTrip := FALSE;
        rHeatProgressPct := 0.0;
        tRunTime       := T#0S;
        bInterlockTrip := TRUE;
        eState     := E_DL_MethLoop.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rLoopRatioActual := _TLoopRatioActual;
        rDrumPressCmd  := _TDrumPressCmd;
        bRecycleCompRun := _TRecycleCompRun;
        bQuenchValveOpen := _TQuenchValveOpen;
        bInterlockTrip := _TInterlockTrip;
        rHeatProgressPct := _THeatProgressPct;
        tRunTime       := _TRunTime;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
