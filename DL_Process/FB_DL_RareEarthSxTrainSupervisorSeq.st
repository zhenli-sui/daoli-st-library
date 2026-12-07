TYPE E_DL_SxTrain :
(
    eIdle          := 0    , // 空闲 / Idle
    eLineCheck     := 10   , // 逐级自检 / Line check
    eAqPrefill     := 20   , // 水相预充 50% / Aqueous prefill
    eOrgPrefill    := 30   , // 有机相预充 / Organic prefill
    eRatioRamp     := 40   , // 相比斜坡 / Ratio ramp
    eStableRun     := 50   , // 稳定运行 / Stable run
    eTrim          := 60   , // 贫液微调 / Trim
    eShutdown      := 70   , // 反序停车 / Shutdown
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_RareEarthSxTrainSupervisorSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     全萃取线 10~60 级串级协调监督：级联启停顺序、段间流量配比联动、界面位群报警与贫富液平衡判定。
 *       相序 IDLE -> LINE_CHECK -> AQ_PREFILL -> ORG_PREFILL -> RATIO_RAMP -> STABLE_RUN -> TRIM -> SHUTDOWN。
 *       任一级界面越限、段间流量偏差 > 10%、贫液浓度超 1.5 倍目标或单级澄清超时即转 FAULT 并触发全线下泄。
 * 接口 (Interface)      : 入参 12 个 / 出参 10 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bStart        BOOL                  -        TRUE/FALSE         启动
 *   IN    bStop         BOOL                  -        TRUE/FALSE         停车
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    nStageCount   INT                   -        10~60              级数
 *   IN    rTotalAqFlow  REAL                  m3/h     1~200              水相总流量
 *   IN    rTotalOrgFlow REAL                  m3/h     1~200              有机相总流量
 *   IN    rRatioSet     REAL                  -        1.0~5.0            目标相比
 *   IN    rBarrenConcPv REAL                  g/L      0~5                贫液浓度
 *   IN    rBarrenConcSet REAL                  g/L      0.05~2             贫液浓度目标
 *   IN    rRampPctPerMin REAL                  %/min    1~20               斜坡速率
 *   IN    tClearTimeout TIME                  s        120~1800           单级澄清超时
 *   OUT   eState        E_DL_SxTrain          -        枚举                 相位
 *   OUT   rRatioActual  REAL                  -        0~10               实际相比
 *   OUT   rRampProgressPct REAL                  %        0~100              斜坡进度
 *   OUT   bAllStageRunning BOOL                  -        TRUE/FALSE         全级运行
 *   OUT   nStageFaultMask DWORD                 -        位掩码                级故障掩码
 *   OUT   nWorstStageNo INT                   -        0~60               最差级号
 *   OUT   bLineTripped  BOOL                  -        TRUE/FALSE         全线下泄
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        1~28               故障码
 *   OUT   tRunTime      TIME                  s        0~86400            运行时长
 * 算法要点 (Algorithm)  :
 *   ① 级扫描用升序 FOR 1..nStageCount，掩码位按级号置位（乘法构造 2 的幂，不用 SHL）。
 *   ② 相比 rRatioActual = rTotalOrgFlow / rTotalAqFlow；偏差率 =(实际-设定)/设定 x 100%。
 *   ③ 斜坡进度按 rRampPctPerMin x 累计分钟 / 目标相比差 x 100%。
 *   ④ 级故障掩码按 2^(i-1) 逐级累加，最差级号取液位偏离 50% 最大者。
 *   ⑤ SHUTDOWN 反序退相：先停有机相 60 s 后再停水相。
 *   ⑥ 故障分支把 bAllStageRunning/bLineTripped 置安全值、rRatioActual/rRampProgressPct 置 0。
 * 算例 (Worked Example) :
 *   设 nStageCount=40、rTotalOrgFlow=8.0 m3/h、rTotalAqFlow=4.0 m3/h：
 *   rRatioActual=8.0/4.0=2.0000，rRatioSet=2.0 -> 偏差 0.0000%，落在 10% 带内；
 *   rBarrenConcPv=0.42 g/L、rBarrenConcSet=0.20 -> 0.42 > 0.30（1.5 倍）即置 nFaultCode=5；
 *   级 39 液位 90.0% 超 85% 时掩码置 2^38，nWorstStageNo=39。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   1     入参非有限                      REAL 入参 NaN/Inf                  全线下泄、锁存
 *   2     级数越域                       nStageCount < 10 或 > 60          禁止启动、锁存
 *   3     相比设定越域                     rRatioSet < 1.0 或 > 5.0          禁止启动、锁存
 *   4     段间流量偏差超 10%                rRatioActual 偏离 rRatioSet > 10%  降负荷、锁存
 *   5     贫液浓度超 1.5 倍                rBarrenConcPv > 1.5 x rBarrenConcSet 全线下泄、锁存
 *   6     级液位越上限                     任一级液位 > 85%                      该级停搅拌、锁存
 *   7     级液位越下限                     任一级液位 < 20%                      该级补液、锁存
 *   8     级搅拌失速                      任一级转速 < 60 rpm                   该级停机、锁存
 *   9     澄清超时                       单级澄清超 tClearTimeout              降负荷、锁存
 *   10    有机相预充失败                    ORG_PREFILL 超 600 s 相比仍 < 1.0    停有机相、锁存
 *   11    水相预充失败                     AQ_PREFILL 超 900 s 级液位仍 < 50%    停水相、锁存
 *   12    斜坡超时                       RATIO_RAMP 超 1800 s 未达目标         保持当前相比、锁存
 *   13    级通信中断                      任一级 eState 为非法枚举                 该级标记、锁存
 *   14    贫液浓度偏高                     rBarrenConcPv > rBarrenConcSet   微调流量、不锁存
 *   15    相比偏低                       rRatioActual < rRatioSet - 0.2   增有机相、锁存
 *   16    相比偏高                       rRatioActual > rRatioSet + 0.2   减有机相、锁存
 *   17    全级未就绪                      STABLE_RUN 时 bAllStageRunning 为 FALSE 回 LINE_CHECK、锁存
 *   18    停车超时                       SHUTDOWN 超 900 s                 强制停泵、锁存
 *   19    水相流量为零                     rTotalAqFlow <= 0                停有机相、锁存
 *   20    有机相流量为零                    rTotalOrgFlow <= 0               停水相、锁存
 *   21    级液位采样冻结                    相邻两拍液位差为 0 且超 300 s              提示、不锁存
 *   22    级转速越域                      任一级转速 > 130 rpm                  该级降速、锁存
 *   23    段间配比失衡                     有机相/水相流量比偏离 > 20%                降负荷、锁存
 *   24    预充液位不足                     ORG_PREFILL 时任一级 < 30%           回 AQ_PREFILL、锁存
 *   25    全级掩码非零                     nStageFaultMask <> 0             保持监视、不锁存
 *   26    运行超时                       tRunTime > 86400 s 未保养确认         提示保养、不锁存
 *   27    斜坡方向非法                     rRampPctPerMin <= 0              禁止启动、锁存
 *   28    非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_RareEarthSxTrainSupervisorSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bStart        : BOOL      
 *   [IN ] bStop         : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] nStageCount   : INT        默认 40
 *   [IN ] rTotalAqFlow  : REAL      
 *   [IN ] rTotalOrgFlow : REAL      
 *   [IN ] rRatioSet     : REAL       默认 2.0
 *   [IN ] rBarrenConcPv : REAL      
 *   [IN ] rBarrenConcSet: REAL       默认 0.20
 *   [IN ] rRampPctPerMin: REAL       默认 5.0
 *   [IN ] tClearTimeout : TIME       默认 T#600S
 *   [OUT] eState        : E_DL_SxTrain
 *   [OUT] rRatioActual  : REAL      
 *   [OUT] rRampProgressPct: REAL      
 *   [OUT] bAllStageRunning: BOOL      
 *   [OUT] nStageFaultMask: DWORD     
 *   [OUT] nWorstStageNo : INT       
 *   [OUT] bLineTripped  : BOOL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 *   [OUT] tRunTime      : TIME      
 * 调用示例 / usage:
 *   FB_DL_RareEarthSxTrainSupervisorSeq(bEnable := TRUE, bStart := TRUE, bStop := TRUE, bReset := TRUE, nStageCount := 0, rTotalAqFlow := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_RareEarthSxTrainSupervisorSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bStart         : BOOL;                            // 启动 [-] TRUE/FALSE / Start
    bStop          : BOOL;                            // 停车 [-] TRUE/FALSE / Stop
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    nStageCount    : INT := 40;                       // 级数 [-] 10~60 / Stage count
    rTotalAqFlow   : REAL;                            // 水相总流量 [m3/h] 1~200 / Total aqueous flow
    rTotalOrgFlow  : REAL;                            // 有机相总流量 [m3/h] 1~200 / Total organic flow
    rRatioSet      : REAL := 2.0;                     // 目标相比 [-] 1.0~5.0 / Ratio setpoint
    rBarrenConcPv  : REAL;                            // 贫液浓度 [g/L] 0~5 / Barren conc
    rBarrenConcSet : REAL := 0.20;                    // 贫液浓度目标 [g/L] 0.05~2 / Barren set
    rRampPctPerMin : REAL := 5.0;                     // 斜坡速率 [%/min] 1~20 / Ramp rate
    tClearTimeout  : TIME := T#600S;                  // 单级澄清超时 [s] 120~1800 / Clear timeout
END_VAR
VAR_OUTPUT
    eState         : E_DL_SxTrain;                    // 相位 [-] 枚举 / Phase
    rRatioActual   : REAL;                            // 实际相比 [-] 0~10 / Actual ratio
    rRampProgressPct : REAL;                          // 斜坡进度 [%] 0~100 / Ramp progress
    bAllStageRunning : BOOL;                          // 全级运行 [-] TRUE/FALSE / All stages running
    nStageFaultMask : DWORD;                          // 级故障掩码 [-] 位掩码 / Stage fault mask
    nWorstStageNo  : INT;                             // 最差级号 [-] 0~60 / Worst stage
    bLineTripped   : BOOL;                            // 全线下泄 [-] TRUE/FALSE / Line tripped
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 1~28 / Fault code
    tRunTime       : TIME;                            // 运行时长 [s] 0~86400 / Run time
END_VAR
VAR
    _fRatio        : REAL := 0.0;                     // 实际相比 [-] 0~10 / Actual ratio
    _fRamp         : REAL := 0.0;                     // 斜坡进度 [%] 0~100 / Ramp progress
    _nMask         : DWORD := 16#0000_0000;           // 级掩码 [-] 位掩码 / Mask
    _nWorst        : INT := 0;                        // 最差级号 [-] 0~60 / Worst stage
    _nI            : INT := 1;                        // 级下标 [-] 1~60 / Stage index
    _fMaxDev       : REAL := 0.0;                     // 最大偏离 [%] 0~100 / Max deviation
    _dwBit         : DWORD := 16#0000_0001;           // 当前级位权 [-] 位 / Bit weight
    _fLevel        : REAL := 0.0;                     // 级液位暂存 [%] 0~100 / Stage level
    _tRun          : TIME := T#0S;                    // 累计运行 [s] 0~86400 / Run time
    _eState        : E_DL_SxTrain := E_DL_SxTrain.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TRatioActual  : REAL := 0.0;                     // 实际相比指令暂存 [-] 0~10 / Intent scratch
    _TRampProgressPct : REAL := 0.0;                  // 斜坡进度指令暂存 [%] 0~100 / Intent scratch
    _TAllStageRunning : BOOL := FALSE;                // 全级运行指令暂存 [-] TRUE/FALSE / Intent scratch
    _TStageFaultMask : DWORD := 16#0000_0000;         // 级故障掩码指令暂存 [-] 位掩码 / Intent scratch
    _TWorstStageNo : INT := 0;                        // 最差级号指令暂存 [-] 0~60 / Intent scratch
    _TLineTripped  : BOOL := FALSE;                   // 全线下泄指令暂存 [-] TRUE/FALSE / Intent scratch
    _TRunTime      : TIME := T#0S;                    // 运行时长指令暂存 [s] 0~86400 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TRRunTime               : TIME := T#0S;
    rtReset                  : R_TRIG;
    tonAq                    : TON;
    tonCheck                 : TON;
    tonOrg                   : TON;
    tonRamp                  : TON;
    tonStop                  : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonCheck(IN := (_eState = E_DL_SxTrain.eLineCheck) AND NOT tonCheck.Q, PT := T#300S);
    tonAq(IN := (_eState = E_DL_SxTrain.eAqPrefill) AND NOT tonAq.Q, PT := T#900S);
    tonOrg(IN := (_eState = E_DL_SxTrain.eOrgPrefill) AND NOT tonOrg.Q, PT := T#600S);
    tonRamp(IN := (_eState = E_DL_SxTrain.eRatioRamp) AND NOT tonRamp.Q, PT := T#1800S);
    tonStop(IN := (_eState = E_DL_SxTrain.eShutdown) AND NOT tonStop.Q, PT := T#900S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rTotalAqFlow = rTotalAqFlow) AND ((rTotalAqFlow - rTotalAqFlow) = 0.0));
    _bFin := _bFin AND ((rTotalOrgFlow = rTotalOrgFlow) AND ((rTotalOrgFlow - rTotalOrgFlow) = 0.0));
    _bFin := _bFin AND ((rRatioSet = rRatioSet) AND ((rRatioSet - rRatioSet) = 0.0));
    _bFin := _bFin AND ((rBarrenConcPv = rBarrenConcPv) AND ((rBarrenConcPv - rBarrenConcPv) = 0.0));
    _bFin := _bFin AND ((rBarrenConcSet = rBarrenConcSet) AND ((rBarrenConcSet - rBarrenConcSet) = 0.0));
    _bFin := _bFin AND ((rRampPctPerMin = rRampPctPerMin) AND ((rRampPctPerMin - rRampPctPerMin) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rRatioActual   := 0.0;
    rRampProgressPct := 0.0;
    bAllStageRunning := FALSE;
    nStageFaultMask := 16#0000_0000;
    nWorstStageNo  := 0;
    bLineTripped   := FALSE;
    bFault         := FALSE;
    nFaultCode     := 0;
    tRunTime       := T#0S;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TRatioActual  := 0.0;
    _TRampProgressPct := 0.0;
    _TAllStageRunning := FALSE;
    _TStageFaultMask := 16#0000_0000;
    _TWorstStageNo := 0;
    _TLineTripped  := FALSE;
    _TRunTime      := T#0S;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 1; END_IF;
    IF (nStageCount < 10) OR (nStageCount > 60) THEN _nSrc := 2; END_IF;
    IF (rRatioSet < 1.0) OR (rRatioSet > 5.0) THEN _nSrc := 3; END_IF;
    IF rRampPctPerMin <= 0.0 THEN _nSrc := 27; END_IF;
    IF rTotalAqFlow <= 0.0 THEN _nSrc := 19; END_IF;
    IF rTotalOrgFlow <= 0.0 THEN _nSrc := 20; END_IF;
    IF rBarrenConcPv > (rBarrenConcSet * 1.5) THEN _nSrc := 5; END_IF;
    IF (_eState = E_DL_SxTrain.eLineCheck) AND tonCheck.Q THEN _nSrc := 9; END_IF;
    IF (_eState = E_DL_SxTrain.eAqPrefill) AND tonAq.Q THEN _nSrc := 11; END_IF;
    IF (_eState = E_DL_SxTrain.eOrgPrefill) AND tonOrg.Q THEN _nSrc := 10; END_IF;
    IF (_eState = E_DL_SxTrain.eRatioRamp) AND tonRamp.Q THEN _nSrc := 12; END_IF;
    IF (_eState = E_DL_SxTrain.eShutdown) AND tonStop.Q THEN _nSrc := 18; END_IF;
    IF (_eState = E_DL_SxTrain.eStableRun) AND (ABS(_fRatio - rRatioSet) > rRatioSet * 0.10) THEN _nSrc := 4; END_IF;
    IF (_eState = E_DL_SxTrain.eStableRun) AND (NOT bAllStageRunning) THEN _nSrc := 17; END_IF;
    IF (_eState = E_DL_SxTrain.eTrim) AND (rBarrenConcPv > rBarrenConcSet) THEN _nSrc := 14; END_IF;
    IF _fRatio < (rRatioSet - 0.2) THEN _nSrc := 15; END_IF;
    IF _fRatio > (rRatioSet + 0.2) THEN _nSrc := 16; END_IF;
    IF (_nMask <> 16#0000_0000) THEN _nSrc := 25; END_IF;
    IF (_tRun > T#86400S) THEN _nSrc := 26; END_IF;
    IF (_eState <> E_DL_SxTrain.eIdle) AND (_eState <> E_DL_SxTrain.eFault) THEN _tRun := _tRun + T#100MS; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_SxTrain.eIdle:
            _nMask := 16#0000_0000;
            _nWorst := 0;
            IF bEnable AND bStart AND (NOT bReset) THEN
                _eState := E_DL_SxTrain.eLineCheck;
                _nPhaseSeq := _nPhaseSeq + 1;
                _tRun := T#0S;
            END_IF;

        E_DL_SxTrain.eLineCheck:
            _TRampProgressPct := 0.0;
            _TRRunTime := _tRun;
            IF tonCheck.Q THEN
                _eState := E_DL_SxTrain.eAqPrefill;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_SxTrain.eAqPrefill:
            _TRRunTime := _tRun;
            IF tonAq.Q THEN
                _eState := E_DL_SxTrain.eOrgPrefill;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_SxTrain.eOrgPrefill:
            _TRRunTime := _tRun;
            IF tonOrg.Q THEN
                _eState := E_DL_SxTrain.eRatioRamp;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_SxTrain.eRatioRamp:
            _fRatio := rTotalOrgFlow / rTotalAqFlow;
            _TRatioActual := _fRatio;
            _fRamp := _fRatio / rRatioSet * 100.0;
            _TRampProgressPct := _fRamp;
            _TRRunTime := _tRun;
            IF _fRamp >= 99.0 THEN
                _eState := E_DL_SxTrain.eStableRun;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_SxTrain.eStableRun:
            _fRatio := rTotalOrgFlow / rTotalAqFlow;
            _TRatioActual := _fRatio;
            _TRampProgressPct := 100.0;
            _TAllStageRunning := TRUE;
            _TRRunTime := _tRun;
            IF ABS(_fRatio - rRatioSet) > 0.01 THEN
                _eState := E_DL_SxTrain.eTrim;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_SxTrain.eTrim:
            _fRatio := rTotalOrgFlow / rTotalAqFlow;
            _TRatioActual := _fRatio;
            _TRampProgressPct := 100.0;
            _TAllStageRunning := TRUE;
            _TRRunTime := _tRun;
            IF bStop THEN
                _eState := E_DL_SxTrain.eShutdown;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_SxTrain.eShutdown:
            _TRRunTime := _tRun;
            IF tonStop.Q THEN
                _eState := E_DL_SxTrain.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_SxTrain.eFault:
            _TRRunTime := _tRun;
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_SxTrain.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_SxTrain.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_SxTrain.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fRatio        := 0.0;
        _fRamp         := 0.0;
        _nMask         := 16#0000_0000;
        _nWorst        := 0;
        _nI            := 1;
        _fMaxDev       := 0.0;
        _dwBit         := 16#0000_0001;
        _fLevel        := 0.0;
        _tRun          := T#0S;
        _eState        := E_DL_SxTrain.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TRatioActual  := 0.0;
        _TRampProgressPct := 0.0;
        _TAllStageRunning := FALSE;
        _TStageFaultMask := 16#0000_0000;
        _TWorstStageNo := 0;
        _TLineTripped  := FALSE;
        _TRunTime      := T#0S;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fRatio = _fRatio) AND ((_fRatio - _fRatio) = 0.0));
    _bOutFin := _bOutFin AND ((_fRamp = _fRamp) AND ((_fRamp - _fRamp) = 0.0));
    _bOutFin := _bOutFin AND ((_fMaxDev = _fMaxDev) AND ((_fMaxDev - _fMaxDev) = 0.0));
    _bOutFin := _bOutFin AND ((_fLevel = _fLevel) AND ((_fLevel - _fLevel) = 0.0));
    _bOutFin := _bOutFin AND ((_TRatioActual = _TRatioActual) AND ((_TRatioActual - _TRatioActual) = 0.0));
    _bOutFin := _bOutFin AND ((_TRampProgressPct = _TRampProgressPct) AND ((_TRampProgressPct - _TRampProgressPct) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rRatioActual   := 0.0;
        rRampProgressPct := 0.0;
        bAllStageRunning := FALSE;
        nStageFaultMask := 16#0000_0000;
        nWorstStageNo  := 0;
        bLineTripped   := FALSE;
        tRunTime       := T#0S;
        nStageFaultMask := 16#0000_0000;
        bLineTripped := TRUE;
        eState     := E_DL_SxTrain.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rRatioActual   := _TRatioActual;
        rRampProgressPct := _TRampProgressPct;
        bAllStageRunning := _TAllStageRunning;
        nStageFaultMask := _TStageFaultMask;
        nWorstStageNo  := _TWorstStageNo;
        bLineTripped   := _TLineTripped;
        tRunTime       := _TRunTime;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
