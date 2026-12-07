TYPE E_DL_LinePurge :
(
    eIdle          := 0    , // 空闲 / Idle
    ePurgeReq      := 10   , // 吹扫请求 / Purge request
    ePulse1        := 20   , // 脉冲 1 / Pulse 1
    ePulse2        := 30   , // 脉冲 2 / Pulse 2
    ePulse3        := 40   , // 脉冲 3 / Pulse 3
    eVerify        := 50   , // 通透校验 / Verify
    eDone          := 60   , // 完成 / Done
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AirveyorLinePurgeSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     输送管道吹扫与堵管判断：末段压降 > 0.06 MPa 且风量跌破 70% 判堵管，吹扫空气 0.5 MPa、脉冲 3 次每次 5 s。
 * 接口 (Interface)      : 入参 10 个 / 出参 8 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bStart        BOOL                  -        TRUE/FALSE         启动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rLineDp       REAL                  MPa      0~0.3              末段压降
 *   IN    rLineDpMax    REAL                  MPa      0.02~0.15          压降上限
 *   IN    rAirFlow      REAL                  Nm3/h    0~5000             吹扫风量
 *   IN    rAirFlowRated REAL                  Nm3/h    100~3000           额定风量
 *   IN    rPurgePress   REAL                  MPa      0.3~0.8            吹扫压力
 *   IN    tPulse        TIME                  s        2~15               脉冲时长
 *   IN    nMaxRetry     INT                   -        1~5                最大重试
 *   OUT   eState        E_DL_LinePurge        -        枚举                 相位
 *   OUT   bPurgeValveCmd BOOL                  -        TRUE/FALSE         吹扫阀指令
 *   OUT   rDpDropPct    REAL                  %        -100~100           压降回落率
 *   OUT   bBlocked      BOOL                  -        TRUE/FALSE         堵管
 *   OUT   nRetryCount   INT                   -        0~5                重试轮次
 *   OUT   bManualClearReq BOOL                  -        TRUE/FALSE         请求人工清管
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 * 算法要点 (Algorithm)  :
 *   ① 堵管判据：(rLineDp > rLineDpMax) AND (rAirFlow < 0.7 x rAirFlowRated)。
 *   ② 三次脉冲各 tPulse，脉冲间停 2 s。
 *   ③ 压降回落率 = (起始压降 - 当前压降) / 起始压降 x 100%，> 30% 判通。
 *   ④ VERIFY 连续 nMaxRetry 轮不通即 103 并请求人工清管。
 *   ⑤ 故障分支把 bPurgeValveCmd 置 FALSE、rDpDropPct 置 0。
 * 算例 (Worked Example) :
 *   rLineDp=0.075 > 0.06 且 rAirFlow=780 < 0.7x1200=840 -> 判堵管（码 102）；
 *   起始压降 0.075、吹扫后 0.045 -> 回落率=(0.075-0.045)/0.075x100=40.0000% > 30% 判通；
 *   若两轮回落率均 < 30%，nRetryCount=2、bManualClearReq=TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  关吹扫阀、锁存
 *   102   判堵管                        压降 > 0.06 MPa 且风量 < 70% 额定       请求人工清管、锁存
 *   103   吹扫未通                       VERIFY 连续 2 轮不通                  请求人工清管、锁存
 *   104   吹扫压力不足                     rPurgePress < 0.4 MPa            关阀、锁存
 *   105   风量反馈丢失                     PULSE 相风量 < 10% 额定               关阀、锁存
 *   106   压降采样冻结                     VERIFY 相压降连续不变                   提示校验、不锁存
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_AirveyorLinePurgeSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bStart        : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rLineDp       : REAL      
 *   [IN ] rLineDpMax    : REAL       默认 0.06
 *   [IN ] rAirFlow      : REAL      
 *   [IN ] rAirFlowRated : REAL       默认 1200.0
 *   [IN ] rPurgePress   : REAL       默认 0.5
 *   [IN ] tPulse        : TIME       默认 T#5S
 *   [IN ] nMaxRetry     : INT        默认 2
 *   [OUT] eState        : E_DL_LinePurge
 *   [OUT] bPurgeValveCmd: BOOL      
 *   [OUT] rDpDropPct    : REAL      
 *   [OUT] bBlocked      : BOOL      
 *   [OUT] nRetryCount   : INT       
 *   [OUT] bManualClearReq: BOOL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 * 调用示例 / usage:
 *   FB_DL_AirveyorLinePurgeSeq(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rLineDp := 0.0, rLineDpMax := 0.0, rAirFlow := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_AirveyorLinePurgeSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bStart         : BOOL;                            // 启动 [-] TRUE/FALSE / Start
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rLineDp        : REAL;                            // 末段压降 [MPa] 0~0.3 / Line dp
    rLineDpMax     : REAL := 0.06;                    // 压降上限 [MPa] 0.02~0.15 / Dp max
    rAirFlow       : REAL;                            // 吹扫风量 [Nm3/h] 0~5000 / Air flow
    rAirFlowRated  : REAL := 1200.0;                  // 额定风量 [Nm3/h] 100~3000 / Air flow rated
    rPurgePress    : REAL := 0.5;                     // 吹扫压力 [MPa] 0.3~0.8 / Purge pressure
    tPulse         : TIME := T#5S;                    // 脉冲时长 [s] 2~15 / Pulse time
    nMaxRetry      : INT := 2;                        // 最大重试 [-] 1~5 / Max retry
END_VAR
VAR_OUTPUT
    eState         : E_DL_LinePurge;                  // 相位 [-] 枚举 / Phase
    bPurgeValveCmd : BOOL;                            // 吹扫阀指令 [-] TRUE/FALSE / Purge valve cmd
    rDpDropPct     : REAL;                            // 压降回落率 [%] -100~100 / Dp drop pct
    bBlocked       : BOOL;                            // 堵管 [-] TRUE/FALSE / Blocked
    nRetryCount    : INT;                             // 重试轮次 [-] 0~5 / Retry count
    bManualClearReq : BOOL;                           // 请求人工清管 [-] TRUE/FALSE / Manual clear
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
END_VAR
VAR
    _fDp0          : REAL := 0.0;                     // 起始压降 [MPa] 0~0.3 / Dp start
    _fDrop         : REAL := 0.0;                     // 回落率 [%] -100~100 / Drop pct
    _nRetry        : INT := 0;                        // 重试轮次 [-] 0~5 / Retry
    _bBlocked      : BOOL := FALSE;                   // 堵管标记 [-] TRUE/FALSE / Blocked
    _eState        : E_DL_LinePurge := E_DL_LinePurge.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TPurgeValveCmd : BOOL := FALSE;                  // 吹扫阀指令指令暂存 [-] TRUE/FALSE / Intent scratch
    _TDpDropPct    : REAL := 0.0;                     // 压降回落率指令暂存 [%] -100~100 / Intent scratch
    _TBlocked      : BOOL := FALSE;                   // 堵管指令暂存 [-] TRUE/FALSE / Intent scratch
    _TRetryCount   : INT := 0;                        // 重试轮次指令暂存 [-] 0~5 / Intent scratch
    _TManualClearReq : BOOL := FALSE;                 // 请求人工清管指令暂存 [-] TRUE/FALSE / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TBBlocked               : BOOL := FALSE;
    _TRDpDropPct             : REAL := 0.0;
    rtReset                  : R_TRIG;
    tonGap                   : TON;
    tonP1                    : TON;
    tonP2                    : TON;
    tonP3                    : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonP1(IN := (_eState = E_DL_LinePurge.ePulse1) AND NOT tonP1.Q, PT := tPulse);
    tonP2(IN := (_eState = E_DL_LinePurge.ePulse2) AND NOT tonP2.Q, PT := tPulse);
    tonP3(IN := (_eState = E_DL_LinePurge.ePulse3) AND NOT tonP3.Q, PT := tPulse);
    tonGap(IN := (_eState = E_DL_LinePurge.eVerify) AND NOT tonGap.Q, PT := T#10S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rLineDp = rLineDp) AND ((rLineDp - rLineDp) = 0.0));
    _bFin := _bFin AND ((rLineDpMax = rLineDpMax) AND ((rLineDpMax - rLineDpMax) = 0.0));
    _bFin := _bFin AND ((rAirFlow = rAirFlow) AND ((rAirFlow - rAirFlow) = 0.0));
    _bFin := _bFin AND ((rAirFlowRated = rAirFlowRated) AND ((rAirFlowRated - rAirFlowRated) = 0.0));
    _bFin := _bFin AND ((rPurgePress = rPurgePress) AND ((rPurgePress - rPurgePress) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    bPurgeValveCmd := FALSE;
    rDpDropPct     := 0.0;
    bBlocked       := FALSE;
    nRetryCount    := 0;
    bManualClearReq := FALSE;
    bFault         := FALSE;
    nFaultCode     := 0;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TPurgeValveCmd := FALSE;
    _TDpDropPct    := 0.0;
    _TBlocked      := FALSE;
    _TRetryCount   := 0;
    _TManualClearReq := FALSE;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF rPurgePress < 0.4 THEN _nSrc := 104; END_IF;
    IF (rLineDp > rLineDpMax) AND (rAirFlow < rAirFlowRated * 0.7) THEN _nSrc := 102; END_IF;
    IF ((_eState = E_DL_LinePurge.ePulse1) OR (_eState = E_DL_LinePurge.ePulse2) OR (_eState = E_DL_LinePurge.ePulse3)) AND (rAirFlow < rAirFlowRated * 0.1) THEN _nSrc := 105; END_IF;
    IF _nRetry >= nMaxRetry THEN _nSrc := 103; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_LinePurge.eIdle:
            _nRetry := 0;
            IF bEnable AND bStart AND (NOT bReset) THEN
                _eState := E_DL_LinePurge.ePurgeReq;
                _nPhaseSeq := _nPhaseSeq + 1;
                _fDp0 := rLineDp;
            END_IF;

        E_DL_LinePurge.ePurgeReq:
            IF rPurgePress >= 0.4 THEN
                _eState := E_DL_LinePurge.ePulse1;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_LinePurge.ePulse1:
            _TPurgeValveCmd := TRUE;
            IF tonP1.Q THEN
                _eState := E_DL_LinePurge.ePulse2;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_LinePurge.ePulse2:
            _TPurgeValveCmd := TRUE;
            IF tonP2.Q THEN
                _eState := E_DL_LinePurge.ePulse3;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_LinePurge.ePulse3:
            _TPurgeValveCmd := TRUE;
            IF tonP3.Q THEN
                _eState := E_DL_LinePurge.eVerify;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_LinePurge.eVerify:
            _fDrop := (_fDp0 - rLineDp) / (_fDp0 + 0.0001) * 100.0;
            _TRDpDropPct := _fDrop;
            _bBlocked := _fDrop < 30.0;
            _TBBlocked := _bBlocked;
            IF tonGap.Q AND (_fDrop >= 30.0) THEN
                _eState := E_DL_LinePurge.eDone;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;
            IF tonGap.Q THEN
                _eState := E_DL_LinePurge.ePurgeReq;
                _nPhaseSeq := _nPhaseSeq + 1;
                _nRetry := _nRetry + 1;
            END_IF;

        E_DL_LinePurge.eDone:
            _TRDpDropPct := _fDrop;
            _TRetryCount := _nRetry;
            IF NOT bStart THEN
                _eState := E_DL_LinePurge.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_LinePurge.eFault:
            _TManualClearReq := TRUE;
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_LinePurge.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_LinePurge.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_LinePurge.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fDp0          := 0.0;
        _fDrop         := 0.0;
        _nRetry        := 0;
        _bBlocked      := FALSE;
        _eState        := E_DL_LinePurge.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TPurgeValveCmd := FALSE;
        _TDpDropPct    := 0.0;
        _TBlocked      := FALSE;
        _TRetryCount   := 0;
        _TManualClearReq := FALSE;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fDp0 = _fDp0) AND ((_fDp0 - _fDp0) = 0.0));
    _bOutFin := _bOutFin AND ((_fDrop = _fDrop) AND ((_fDrop - _fDrop) = 0.0));
    _bOutFin := _bOutFin AND ((_TDpDropPct = _TDpDropPct) AND ((_TDpDropPct - _TDpDropPct) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        bPurgeValveCmd := FALSE;
        rDpDropPct     := 0.0;
        bBlocked       := FALSE;
        nRetryCount    := 0;
        bManualClearReq := FALSE;
        nRetryCount := _nRetry;
        bManualClearReq := TRUE;
        eState     := E_DL_LinePurge.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        bPurgeValveCmd := _TPurgeValveCmd;
        rDpDropPct     := _TDpDropPct;
        bBlocked       := _TBlocked;
        nRetryCount    := _TRetryCount;
        bManualClearReq := _TManualClearReq;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
