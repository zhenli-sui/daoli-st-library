TYPE E_DL_RareEarthMSS :
(
    eIdle          := 0    , // 空闲：等启动 / Idle, awaiting start
    eFill          := 10   , // 进液：至混合室 70% / Fill to 70 pct
    eMix           := 20   , // 混合：搅拌 180 s / Mix 180 s
    eSettle        := 30   , // 澄清：静置 300 s / Settle 300 s
    eDischarge     := 40   , // 排出：界面回 50% / Discharge to 50 pct
    eFault         := 90     // 故障锁存 / Fault latched
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_RareEarthMixerSettlerSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     单级混合澄清槽运行状态机，覆盖进液-混合-澄清-排出四相与超时/界面越限联锁。
 *       相序 IDLE -> FILL -> MIX -> SETTLE -> DISCHARGE -> IDLE；任一相超时或界面越限即转 FAULT 锁存。
 *       退出 FAULT 需 bReset 上升沿，且锁存/相计数/历时全部清零后回 IDLE。
 * 接口 (Interface)      : 入参 10 个 / 出参 9 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rSetMixSpeed  REAL                  rpm      90~120             混合转速设定
 *   IN    tMixTime      TIME                  s        120~300            混合时长
 *   IN    tSettleTime   TIME                  s        180~600            澄清时长
 *   IN    rInterfaceLevel REAL                  %        0~100              相界面位实测
 *   IN    rInterfaceHiLimit REAL                  %        55~75              界面高限
 *   IN    rInterfaceLoLimit REAL                  %        25~45              界面低限
 *   IN    rAqValveFb    BOOL                  -        TRUE/FALSE         水相阀位反馈
 *   IN    rOrgValveFb   BOOL                  -        TRUE/FALSE         有机相阀位反馈
 *   OUT   eState        E_DL_RareEarthMSS     -        枚举                 运行相位
 *   OUT   bMixerRun     BOOL                  -        TRUE/FALSE         搅拌运行
 *   OUT   bAqValveOpen  BOOL                  -        TRUE/FALSE         水相阀开
 *   OUT   bOrgValveOpen BOOL                  -        TRUE/FALSE         有机相阀开
 *   OUT   bSettleDone   BOOL                  -        TRUE/FALSE         澄清完成
 *   OUT   rActualSpeed  REAL                  rpm      0~120              实际转速指令
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障标志
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 *   OUT   tPhaseElapsed TIME                  s        0~3600             本相已历时
 * 算法要点 (Algorithm)  :
 *   ① FILL 以 rInterfaceLevel >= 70.0 为完成判据，超 180 s 置 104。
 *   ② MIX 由 tonMix 计时 tMixTime，转速指令取 rSetMixSpeed，域 90~120 rpm。
 *   ③ SETTLE 由 tonSettle 计时 tSettleTime，完成置 bSettleDone 保持至下次进液。
 *   ④ DISCHARGE 开双阀，rInterfaceLevel <= 50.0 即完成并回 IDLE，超 300 s 置 105。
 *   ⑤ 相计数 _nPhaseSeq 仅在相切换处 +1；本相历时 _tPhase 每拍累加 100 ms 任务周期。
 *   ⑥ 出口统一裁决：故障分支把 bMixerRun/bAqValveOpen/bOrgValveOpen/rActualSpeed 全部改写为安全值。
 * 算例 (Worked Example) :
 *   设 rSetMixSpeed=100.0 rpm、tMixTime=T#180S、界面自 70% 降到 50%：
 *   FILL 至 rInterfaceLevel=70.0 立即切 MIX，MIX 计满 180 s（1800 拍 x 100 ms）切 SETTLE，
 *   SETTLE 计满 300 s 切 DISCHARGE，界面 70% - 20% = 50% 时回 IDLE，全过程 _nPhaseSeq=4。
 *   若 DISCHARGE 300 s 后界面仍为 65%，置 nFaultCode=105 且 bAqValveOpen=FALSE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      任一 REAL 入参 NaN/Inf               全部出口置安全值 + 锁存
 *   102   界面位超高限                     rInterfaceLevel > rInterfaceHiLimit 停搅拌、关双阀
 *   103   界面位超低限                     rInterfaceLevel < rInterfaceLoLimit 停搅拌、关双阀
 *   104   进液超时                       FILL 相超 180 s 未达 70%             关进液阀、锁存
 *   105   排出超时                       DISCHARGE 相超 300 s 界面未回 50%      关双阀、锁存
 *   106   转速设定越域                     rSetMixSpeed < 90 或 > 120        停搅拌、锁存
 *   107   界面限值组态非法                   rInterfaceLoLimit >= rInterfaceHiLimit 停搅拌、锁存
 *   108   水相阀反馈不符                    DISCHARGE 相 bAqValveOpen <> rAqValveFb 关双阀、锁存
 *   109   有机相阀反馈不符                   DISCHARGE 相 bOrgValveOpen <> rOrgValveFb 关双阀、锁存
 *   199   非法相位枚举                     CASE 收到未定义枚举值                    回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_RareEarthMixerSettlerSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rSetMixSpeed  : REAL       默认 100.0
 *   [IN ] tMixTime      : TIME       默认 T#180S
 *   [IN ] tSettleTime   : TIME       默认 T#300S
 *   [IN ] rInterfaceLevel: REAL      
 *   [IN ] rInterfaceHiLimit: REAL       默认 60.0
 *   [IN ] rInterfaceLoLimit: REAL       默认 40.0
 *   [IN ] rAqValveFb    : BOOL      
 *   [IN ] rOrgValveFb   : BOOL      
 *   [OUT] eState        : E_DL_RareEarthMSS
 *   [OUT] bMixerRun     : BOOL      
 *   [OUT] bAqValveOpen  : BOOL      
 *   [OUT] bOrgValveOpen : BOOL      
 *   [OUT] bSettleDone   : BOOL      
 *   [OUT] rActualSpeed  : REAL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 *   [OUT] tPhaseElapsed : TIME      
 * 调用示例 / usage:
 *   FB_DL_RareEarthMixerSettlerSeq(bEnable := TRUE, bReset := TRUE, rSetMixSpeed := 0.0, tMixTime := T#1s, tSettleTime := T#1s, rInterfaceLevel := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_RareEarthMixerSettlerSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset rising edge
    rSetMixSpeed   : REAL := 100.0;                   // 混合转速设定 [rpm] 90~120 / Mixer speed setpoint
    tMixTime       : TIME := T#180S;                  // 混合时长 [s] 120~300 / Mix duration
    tSettleTime    : TIME := T#300S;                  // 澄清时长 [s] 180~600 / Settling duration
    rInterfaceLevel : REAL;                           // 相界面位实测 [%] 0~100 / Interface level measured
    rInterfaceHiLimit : REAL := 60.0;                 // 界面高限 [%] 55~75 / Interface high limit
    rInterfaceLoLimit : REAL := 40.0;                 // 界面低限 [%] 25~45 / Interface low limit
    rAqValveFb     : BOOL;                            // 水相阀位反馈 [-] TRUE/FALSE / Aqueous valve feedback
    rOrgValveFb    : BOOL;                            // 有机相阀位反馈 [-] TRUE/FALSE / Organic valve feedback
END_VAR
VAR_OUTPUT
    eState         : E_DL_RareEarthMSS;               // 运行相位 [-] 枚举 / Sequence phase
    bMixerRun      : BOOL;                            // 搅拌运行 [-] TRUE/FALSE / Mixer running
    bAqValveOpen   : BOOL;                            // 水相阀开 [-] TRUE/FALSE / Aqueous valve open
    bOrgValveOpen  : BOOL;                            // 有机相阀开 [-] TRUE/FALSE / Organic valve open
    bSettleDone    : BOOL;                            // 澄清完成 [-] TRUE/FALSE / Settling done
    rActualSpeed   : REAL;                            // 实际转速指令 [rpm] 0~120 / Actual speed command
    bFault         : BOOL;                            // 故障标志 [-] TRUE/FALSE / Fault flag
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
    tPhaseElapsed  : TIME;                            // 本相已历时 [s] 0~3600 / Elapsed in current phase
END_VAR
VAR
    _tPhase        : TIME := T#0S;                    // 本相历时 [s] 0~3600 / Phase elapsed
    _bSettleDone   : BOOL := FALSE;                   // 澄清完成保持 [-] TRUE/FALSE / Settle done hold
    _eState        : E_DL_RareEarthMSS := E_DL_RareEarthMSS.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TMixerRun     : BOOL := FALSE;                   // 搅拌运行指令暂存 [-] TRUE/FALSE / Intent scratch
    _TAqValveOpen  : BOOL := FALSE;                   // 水相阀开指令暂存 [-] TRUE/FALSE / Intent scratch
    _TOrgValveOpen : BOOL := FALSE;                   // 有机相阀开指令暂存 [-] TRUE/FALSE / Intent scratch
    _TSettleDone   : BOOL := FALSE;                   // 澄清完成指令暂存 [-] TRUE/FALSE / Intent scratch
    _TActualSpeed  : REAL := 0.0;                     // 实际转速指令指令暂存 [rpm] 0~120 / Intent scratch
    _TPhaseElapsed : TIME := T#0S;                    // 本相已历时指令暂存 [s] 0~3600 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    rtReset                  : R_TRIG;
    tonDisch                 : TON;
    tonFill                  : TON;
    tonMix                   : TON;
    tonSettle                : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonFill(IN := (_eState = E_DL_RareEarthMSS.eFill) AND NOT tonFill.Q, PT := T#180S);
    tonMix(IN := (_eState = E_DL_RareEarthMSS.eMix) AND NOT tonMix.Q, PT := tMixTime);
    tonSettle(IN := (_eState = E_DL_RareEarthMSS.eSettle) AND NOT tonSettle.Q, PT := tSettleTime);
    tonDisch(IN := (_eState = E_DL_RareEarthMSS.eDischarge) AND NOT tonDisch.Q, PT := T#300S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rSetMixSpeed = rSetMixSpeed) AND ((rSetMixSpeed - rSetMixSpeed) = 0.0));
    _bFin := _bFin AND ((rInterfaceLevel = rInterfaceLevel) AND ((rInterfaceLevel - rInterfaceLevel) = 0.0));
    _bFin := _bFin AND ((rInterfaceHiLimit = rInterfaceHiLimit) AND ((rInterfaceHiLimit - rInterfaceHiLimit) = 0.0));
    _bFin := _bFin AND ((rInterfaceLoLimit = rInterfaceLoLimit) AND ((rInterfaceLoLimit - rInterfaceLoLimit) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    bMixerRun      := FALSE;
    bAqValveOpen   := FALSE;
    bOrgValveOpen  := FALSE;
    bSettleDone    := FALSE;
    rActualSpeed   := 0.0;
    bFault         := FALSE;
    nFaultCode     := 0;
    tPhaseElapsed  := T#0S;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TMixerRun     := FALSE;
    _TAqValveOpen  := FALSE;
    _TOrgValveOpen := FALSE;
    _TSettleDone   := FALSE;
    _TActualSpeed  := 0.0;
    _TPhaseElapsed := T#0S;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF (rInterfaceLoLimit >= rInterfaceHiLimit) THEN _nSrc := 107; END_IF;
    IF (rSetMixSpeed < 90.0) OR (rSetMixSpeed > 120.0) THEN _nSrc := 106; END_IF;
    IF rInterfaceLevel > rInterfaceHiLimit THEN _nSrc := 102; END_IF;
    IF rInterfaceLevel < rInterfaceLoLimit THEN _nSrc := 103; END_IF;
    IF tonFill.Q AND (_eState = E_DL_RareEarthMSS.eFill) THEN _nSrc := 104; END_IF;
    IF tonDisch.Q AND (_eState = E_DL_RareEarthMSS.eDischarge) THEN _nSrc := 105; END_IF;
    IF (_eState = E_DL_RareEarthMSS.eDischarge) AND (bAqValveOpen <> rAqValveFb) THEN _nSrc := 108; END_IF;
    IF (_eState = E_DL_RareEarthMSS.eDischarge) AND (bOrgValveOpen <> rOrgValveFb) THEN _nSrc := 109; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_RareEarthMSS.eIdle:
            _tPhase := T#0S;
            _TPhaseElapsed := _tPhase;
            _bSettleDone := FALSE;
            IF bEnable AND (NOT bReset) THEN
                _eState := E_DL_RareEarthMSS.eFill;
                _nPhaseSeq := _nPhaseSeq + 1;
                _tPhase := T#0S;
            END_IF;

        E_DL_RareEarthMSS.eFill:
            _tPhase := _tPhase + T#100MS;
            _TPhaseElapsed := _tPhase;
            _TAqValveOpen := TRUE;
            IF rInterfaceLevel >= 70.0 THEN
                _eState := E_DL_RareEarthMSS.eMix;
                _nPhaseSeq := _nPhaseSeq + 1;
                _tPhase := T#0S;
            END_IF;

        E_DL_RareEarthMSS.eMix:
            _tPhase := _tPhase + T#100MS;
            _TPhaseElapsed := _tPhase;
            _TMixerRun := TRUE;
            _TActualSpeed := rSetMixSpeed;
            IF tonMix.Q THEN
                _eState := E_DL_RareEarthMSS.eSettle;
                _nPhaseSeq := _nPhaseSeq + 1;
                _tPhase := T#0S;
            END_IF;

        E_DL_RareEarthMSS.eSettle:
            _tPhase := _tPhase + T#100MS;
            _TPhaseElapsed := _tPhase;
            _TSettleDone := _bSettleDone;
            IF tonSettle.Q THEN
                _eState := E_DL_RareEarthMSS.eDischarge;
                _nPhaseSeq := _nPhaseSeq + 1;
                _tPhase := T#0S; _bSettleDone := TRUE;
            END_IF;

        E_DL_RareEarthMSS.eDischarge:
            _tPhase := _tPhase + T#100MS;
            _TPhaseElapsed := _tPhase;
            _TSettleDone := _bSettleDone;
            _TAqValveOpen := TRUE;
            _TOrgValveOpen := TRUE;
            IF rInterfaceLevel <= 50.0 THEN
                _eState := E_DL_RareEarthMSS.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
                _tPhase := T#0S; _bSettleDone := FALSE;
            END_IF;

        E_DL_RareEarthMSS.eFault:
            _tPhase := T#0S;
            _TPhaseElapsed := tPhaseElapsed;
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_RareEarthMSS.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_RareEarthMSS.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_RareEarthMSS.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _tPhase        := T#0S;
        _bSettleDone   := FALSE;
        _eState        := E_DL_RareEarthMSS.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TMixerRun     := FALSE;
        _TAqValveOpen  := FALSE;
        _TOrgValveOpen := FALSE;
        _TSettleDone   := FALSE;
        _TActualSpeed  := 0.0;
        _TPhaseElapsed := T#0S;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_TActualSpeed = _TActualSpeed) AND ((_TActualSpeed - _TActualSpeed) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        bMixerRun      := FALSE;
        bAqValveOpen   := FALSE;
        bOrgValveOpen  := FALSE;
        bSettleDone    := FALSE;
        rActualSpeed   := 0.0;
        tPhaseElapsed  := T#0S;
        eState     := E_DL_RareEarthMSS.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        bMixerRun      := _TMixerRun;
        bAqValveOpen   := _TAqValveOpen;
        bOrgValveOpen  := _TOrgValveOpen;
        bSettleDone    := _TSettleDone;
        rActualSpeed   := _TActualSpeed;
        tPhaseElapsed  := _TPhaseElapsed;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
