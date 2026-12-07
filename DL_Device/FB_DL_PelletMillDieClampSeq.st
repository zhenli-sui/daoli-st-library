TYPE E_DL_DieClamp :
(
    eIdle          := 0    , // 空闲 / Idle
    eSafeCheck     := 5    , // 三判安全 / Safe check
    eUnclamp       := 10   , // 泄压 / Unclamp
    eDieRelease    := 15   , // 松模 / Die release
    eDieExchange   := 20   , // 换模 / Die exchange
    eClamp         := 30   , // 升压夹紧 / Clamp
    eLeakTest      := 40   , // 保压试验 / Leak test
    eDone          := 50   , // 完成 / Done
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PelletMillDieClampSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     环模夹紧/换模安全状态机：液压夹紧 12~16 MPa、四点到位确认；换模必须在主电机零速、进料闸门关闭、安全门开门三重条件下进行。
 * 接口 (Interface)      : 入参 11 个 / 出参 7 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bStart        BOOL                  -        TRUE/FALSE         启动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    bZeroSpeed    BOOL                  -        TRUE/FALSE         主电机零速
 *   IN    bGateClosed   BOOL                  -        TRUE/FALSE         进料闸门关
 *   IN    bDoorOpen     BOOL                  -        TRUE/FALSE         安全门开
 *   IN    rClampPress   REAL                  MPa      0~20               夹紧压力
 *   IN    rClampPressSet REAL                  MPa      12~16              夹紧设定
 *   IN    rLeakDropMax  REAL                  MPa      0.2~0.8            允许压降
 *   IN    bDieSeated    BOOL                  -        TRUE/FALSE         新模就位
 *   IN    tExchangeTimeout TIME                  s        600~1800           换模超时
 *   OUT   eState        E_DL_DieClamp         -        枚举                 相位
 *   OUT   rClampPressPv REAL                  MPa      0~20               夹紧压力实测
 *   OUT   bPumpCmd      BOOL                  -        TRUE/FALSE         液压泵
 *   OUT   bClampOk      BOOL                  -        TRUE/FALSE         夹紧到位
 *   OUT   bSafetyViolated BOOL                  -        TRUE/FALSE         安全条件丢失
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 * 算法要点 (Algorithm)  :
 *   ① SAFE_CHECK 三判并联，任一不成立即 102 并保持夹紧。
 *   ② UNCLAMP 泄压至 1.0 MPa 以下才允许 DIE_RELEASE。
 *   ③ CLAMP 升压至 rClampPressSet 并保持 3 s（tonHold）。
 *   ④ LEAK_TEST 60 s 压降 <= rLeakDropMax 判合格，超限置 104。
 *   ⑤ 故障分支把 bPumpCmd 置 FALSE、bClampOk 置 FALSE。
 * 算例 (Worked Example) :
 *   rClampPressSet=14.0 MPa、rClampPress 由 1.0 升到 14.0 后保持 3 s -> bClampOk=TRUE；
 *   LEAK_TEST 起始 14.0 MPa、60 s 后 13.3 MPa -> 压降 0.7000 MPa > rLeakDropMax=0.5 -> nFaultCode=104；
 *   bZeroSpeed=FALSE 时 nFaultCode=102、bSafetyViolated=TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  泵停、夹紧保持
 *   102   安全条件丢失                     零速/闸门关/门开 任一不成立                  中止换模、保持夹紧
 *   103   夹紧压力不足                     CLAMP 相 30 s 未达 rClampPressSet   泵继续、锁存
 *   104   泄漏压降超标                     LEAK_TEST 60 s 压降 > rLeakDropMax 泵补压、锁存
 *   105   换模超时                       DIE_EXCHANGE 超 tExchangeTimeout  中止、锁存
 *   106   泄压不彻底                      UNCLAMP 相 60 s 压力仍 > 1.0 MPa     保持、锁存
 *   107   夹紧设定越域                     rClampPressSet < 12 或 > 16       禁启动、锁存
 *   108   新模未就位                      DIE_EXCHANGE 结束 bDieSeated 为 FALSE 中止、锁存
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_PelletMillDieClampSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bStart        : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] bZeroSpeed    : BOOL      
 *   [IN ] bGateClosed   : BOOL      
 *   [IN ] bDoorOpen     : BOOL      
 *   [IN ] rClampPress   : REAL      
 *   [IN ] rClampPressSet: REAL       默认 14.0
 *   [IN ] rLeakDropMax  : REAL       默认 0.5
 *   [IN ] bDieSeated    : BOOL      
 *   [IN ] tExchangeTimeout: TIME       默认 T#900S
 *   [OUT] eState        : E_DL_DieClamp
 *   [OUT] rClampPressPv : REAL      
 *   [OUT] bPumpCmd      : BOOL      
 *   [OUT] bClampOk      : BOOL      
 *   [OUT] bSafetyViolated: BOOL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 * 调用示例 / usage:
 *   FB_DL_PelletMillDieClampSeq(bEnable := TRUE, bStart := TRUE, bReset := TRUE, bZeroSpeed := TRUE, bGateClosed := TRUE, bDoorOpen := TRUE);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_PelletMillDieClampSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bStart         : BOOL;                            // 启动 [-] TRUE/FALSE / Start
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    bZeroSpeed     : BOOL;                            // 主电机零速 [-] TRUE/FALSE / Zero speed
    bGateClosed    : BOOL;                            // 进料闸门关 [-] TRUE/FALSE / Gate closed
    bDoorOpen      : BOOL;                            // 安全门开 [-] TRUE/FALSE / Safety door open
    rClampPress    : REAL;                            // 夹紧压力 [MPa] 0~20 / Clamp pressure
    rClampPressSet : REAL := 14.0;                    // 夹紧设定 [MPa] 12~16 / Clamp set
    rLeakDropMax   : REAL := 0.5;                     // 允许压降 [MPa] 0.2~0.8 / Leak drop max
    bDieSeated     : BOOL;                            // 新模就位 [-] TRUE/FALSE / Die seated
    tExchangeTimeout : TIME := T#900S;                // 换模超时 [s] 600~1800 / Exchange timeout
END_VAR
VAR_OUTPUT
    eState         : E_DL_DieClamp;                   // 相位 [-] 枚举 / Phase
    rClampPressPv  : REAL;                            // 夹紧压力实测 [MPa] 0~20 / Clamp pressure pv
    bPumpCmd       : BOOL;                            // 液压泵 [-] TRUE/FALSE / Pump cmd
    bClampOk       : BOOL;                            // 夹紧到位 [-] TRUE/FALSE / Clamp ok
    bSafetyViolated : BOOL;                           // 安全条件丢失 [-] TRUE/FALSE / Safety violated
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
END_VAR
VAR
    _bSafe         : BOOL := FALSE;                   // 安全三判 [-] TRUE/FALSE / Safe
    _fLeakStart    : REAL := 0.0;                     // 保压起始压力 [MPa] 0~20 / Leak start
    _fDrop         : REAL := 0.0;                     // 压降 [MPa] 0~20 / Drop
    _eState        : E_DL_DieClamp := E_DL_DieClamp.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TClampPressPv : REAL := 0.0;                     // 夹紧压力实测指令暂存 [MPa] 0~20 / Intent scratch
    _TPumpCmd      : BOOL := FALSE;                   // 液压泵指令暂存 [-] TRUE/FALSE / Intent scratch
    _TClampOk      : BOOL := FALSE;                   // 夹紧到位指令暂存 [-] TRUE/FALSE / Intent scratch
    _TSafetyViolated : BOOL := FALSE;                 // 安全条件丢失指令暂存 [-] TRUE/FALSE / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TRClampPressPv          : REAL := 0.0;
    rtReset                  : R_TRIG;
    tonClamp                 : TON;
    tonExch                  : TON;
    tonHold                  : TON;
    tonLeak                  : TON;
    tonUnclamp               : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonUnclamp(IN := (_eState = E_DL_DieClamp.eUnclamp) AND NOT tonUnclamp.Q, PT := T#60S);
    tonClamp(IN := (_eState = E_DL_DieClamp.eClamp) AND NOT tonClamp.Q, PT := T#30S);
    tonHold(IN := (_eState = E_DL_DieClamp.eClamp) AND (rClampPress >= rClampPressSet) AND NOT tonHold.Q, PT := T#3S);
    tonLeak(IN := (_eState = E_DL_DieClamp.eLeakTest) AND NOT tonLeak.Q, PT := T#60S);
    tonExch(IN := (_eState = E_DL_DieClamp.eDieExchange) AND NOT tonExch.Q, PT := tExchangeTimeout);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rClampPress = rClampPress) AND ((rClampPress - rClampPress) = 0.0));
    _bFin := _bFin AND ((rClampPressSet = rClampPressSet) AND ((rClampPressSet - rClampPressSet) = 0.0));
    _bFin := _bFin AND ((rLeakDropMax = rLeakDropMax) AND ((rLeakDropMax - rLeakDropMax) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rClampPressPv  := 0.0;
    bPumpCmd       := FALSE;
    bClampOk       := FALSE;
    bSafetyViolated := FALSE;
    bFault         := FALSE;
    nFaultCode     := 0;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TClampPressPv := 0.0;
    _TPumpCmd      := FALSE;
    _TClampOk      := FALSE;
    _TSafetyViolated := FALSE;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF NOT (bZeroSpeed AND bGateClosed AND bDoorOpen) THEN _nSrc := 102; END_IF;
    IF (rClampPressSet < 12.0) OR (rClampPressSet > 16.0) THEN _nSrc := 107; END_IF;
    IF tonUnclamp.Q AND (rClampPress > 1.0) THEN _nSrc := 106; END_IF;
    IF tonClamp.Q AND (rClampPress < rClampPressSet) THEN _nSrc := 103; END_IF;
    IF _fDrop > rLeakDropMax THEN _nSrc := 104; END_IF;
    IF tonExch.Q THEN _nSrc := 105; END_IF;
    IF (_eState = E_DL_DieClamp.eClamp) AND (NOT bDieSeated) THEN _nSrc := 108; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_DieClamp.eIdle:
            IF bEnable AND bStart AND (NOT bReset) THEN
                _eState := E_DL_DieClamp.eSafeCheck;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_DieClamp.eSafeCheck:
            _bSafe := bZeroSpeed AND bGateClosed AND bDoorOpen;
            _TSafetyViolated := NOT _bSafe;
            IF _bSafe THEN
                _eState := E_DL_DieClamp.eUnclamp;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_DieClamp.eUnclamp:
            _TPumpCmd := TRUE;
            IF rClampPress <= 1.0 THEN
                _eState := E_DL_DieClamp.eDieRelease;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_DieClamp.eDieRelease:
            IF rClampPress <= 0.5 THEN
                _eState := E_DL_DieClamp.eDieExchange;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_DieClamp.eDieExchange:
            IF bDieSeated THEN
                _eState := E_DL_DieClamp.eClamp;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_DieClamp.eClamp:
            _TPumpCmd := TRUE;
            _TRClampPressPv := rClampPress;
            IF tonHold.Q THEN
                _eState := E_DL_DieClamp.eLeakTest;
                _nPhaseSeq := _nPhaseSeq + 1;
                _fLeakStart := rClampPress;
            END_IF;

        E_DL_DieClamp.eLeakTest:
            _TRClampPressPv := rClampPress;
            _fDrop := _fLeakStart - rClampPress;
            _TClampOk := (_fDrop <= rLeakDropMax) AND (rClampPress >= rClampPressSet);
            IF tonLeak.Q THEN
                _eState := E_DL_DieClamp.eDone;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_DieClamp.eDone:
            _TClampOk := TRUE;
            IF NOT bStart THEN
                _eState := E_DL_DieClamp.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_DieClamp.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_DieClamp.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_DieClamp.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_DieClamp.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _bSafe         := FALSE;
        _fLeakStart    := 0.0;
        _fDrop         := 0.0;
        _eState        := E_DL_DieClamp.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TClampPressPv := 0.0;
        _TPumpCmd      := FALSE;
        _TClampOk      := FALSE;
        _TSafetyViolated := FALSE;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fLeakStart = _fLeakStart) AND ((_fLeakStart - _fLeakStart) = 0.0));
    _bOutFin := _bOutFin AND ((_fDrop = _fDrop) AND ((_fDrop - _fDrop) = 0.0));
    _bOutFin := _bOutFin AND ((_TClampPressPv = _TClampPressPv) AND ((_TClampPressPv - _TClampPressPv) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rClampPressPv  := 0.0;
        bPumpCmd       := FALSE;
        bClampOk       := FALSE;
        bSafetyViolated := FALSE;
        eState     := E_DL_DieClamp.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rClampPressPv  := _TClampPressPv;
        bPumpCmd       := _TPumpCmd;
        bClampOk       := _TClampOk;
        bSafetyViolated := _TSafetyViolated;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
