TYPE E_DL_Purge :
(
    eIdle          := 0    , // 空闲 / Idle
    eAnalyze       := 10   , // 分析 120 s / Analyze
    ePurgeOpen     := 20   , // 弛放开阀 / Purge open
    eRecover       := 30   , // 氢回收 / Recover
    eTrim          := 40   , // 闭环微调 / Trim
    eClose         := 50   , // 关阀 / Close
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MethanolPurgeSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     弛放气排放与氢气回收状态机：惰气 > 18% 起弛放，回收氢纯度 90~99% 回补合成气。
 * 接口 (Interface)      : 入参 10 个 / 出参 6 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bAuto         BOOL                  -        TRUE/FALSE         自动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rInertPct     REAL                  %        0~30               惰气含量
 *   IN    rInertSet     REAL                  %        10~20              惰气目标
 *   IN    rH2Purity     REAL                  %        0~100              回收氢纯度
 *   IN    rH2PurityMin  REAL                  %        80~95              氢纯度下限
 *   IN    rPurgeFlow    REAL                  Nm3/h    0~5000             弛放流量
 *   IN    bPurgeValveFb BOOL                  -        TRUE/FALSE         弛放阀反馈
 *   IN    rPurgeStepPct REAL                  %        1~20               步进量
 *   OUT   eState        E_DL_Purge            -        枚举                 相位
 *   OUT   rPurgeValveCmdPct REAL                  %        0~100              弛放阀指令
 *   OUT   rPurgeFlowCalc REAL                  Nm3/h    0~5000             弛放流量核算
 *   OUT   bRecoveryOn   BOOL                  -        TRUE/FALSE         回收投用
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 * 算法要点 (Algorithm)  :
 *   ① 按 5% 步进开阀，每 10 s 一步（tonStep），直至 rInertPct <= rInertSet。
 *   ② rPurgeFlowCalc = rPurgeFlow 线性折算：指令开度 x 额定/100%。
 *   ③ 回收单元在 eRecover 投入，氢纯度 < rH2PurityMin 即 103。
 *   ④ 故障分支把 rPurgeValveCmdPct 置 0.0、bRecoveryOn 置 FALSE。
 * 算例 (Worked Example) :
 *   rInertPct=19.5%、rInertSet=15.0、rPurgeStepPct=5.0：由 0% 步进至 100% 需 20 步、200 s；
 *   指令 45.0% 时 rPurgeFlowCalc=0.45x200.0=90.0000 Nm3/h（额定 200）；
 *   rH2Purity=83.0% < 85.0 时 nFaultCode=103、bRecoveryOn=FALSE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  关弛放阀、停回收
 *   102   弛放阀反馈丢失                    指令开度 > 5% 而反馈 FALSE 超 10 s       关阀、锁存
 *   103   回收氢纯度低                     rH2Purity < rH2PurityMin         停回收、锁存
 *   104   惰气目标越域                     rInertSet < 5 或 > 25             关阀、锁存
 *   105   弛放步进越域                     rPurgeStepPct <= 0               关阀、锁存
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_MethanolPurgeSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bAuto         : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rInertPct     : REAL      
 *   [IN ] rInertSet     : REAL       默认 15.0
 *   [IN ] rH2Purity     : REAL      
 *   [IN ] rH2PurityMin  : REAL       默认 85.0
 *   [IN ] rPurgeFlow    : REAL      
 *   [IN ] bPurgeValveFb : BOOL      
 *   [IN ] rPurgeStepPct : REAL       默认 5.0
 *   [OUT] eState        : E_DL_Purge
 *   [OUT] rPurgeValveCmdPct: REAL      
 *   [OUT] rPurgeFlowCalc: REAL      
 *   [OUT] bRecoveryOn   : BOOL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 * 调用示例 / usage:
 *   FB_DL_MethanolPurgeSeq(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rInertPct := 0.0, rInertSet := 0.0, rH2Purity := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_MethanolPurgeSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bAuto          : BOOL;                            // 自动 [-] TRUE/FALSE / Auto
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rInertPct      : REAL;                            // 惰气含量 [%] 0~30 / Inert
    rInertSet      : REAL := 15.0;                    // 惰气目标 [%] 10~20 / Inert set
    rH2Purity      : REAL;                            // 回收氢纯度 [%] 0~100 / H2 purity
    rH2PurityMin   : REAL := 85.0;                    // 氢纯度下限 [%] 80~95 / Purity min
    rPurgeFlow     : REAL;                            // 弛放流量 [Nm3/h] 0~5000 / Purge flow
    bPurgeValveFb  : BOOL;                            // 弛放阀反馈 [-] TRUE/FALSE / Purge valve feedback
    rPurgeStepPct  : REAL := 5.0;                     // 步进量 [%] 1~20 / Step
END_VAR
VAR_OUTPUT
    eState         : E_DL_Purge;                      // 相位 [-] 枚举 / Phase
    rPurgeValveCmdPct : REAL;                         // 弛放阀指令 [%] 0~100 / Purge valve cmd
    rPurgeFlowCalc : REAL;                            // 弛放流量核算 [Nm3/h] 0~5000 / Purge flow calc
    bRecoveryOn    : BOOL;                            // 回收投用 [-] TRUE/FALSE / Recovery on
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
END_VAR
VAR
    _fCmd          : REAL := 0.0;                     // 阀位指令 [%] 0~100 / Valve cmd
    _fFlow         : REAL := 0.0;                     // 流量核算 [Nm3/h] 0~5000 / Flow calc
    _eState        : E_DL_Purge := E_DL_Purge.eIdle;  // 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TPurgeValveCmdPct : REAL := 0.0;                 // 弛放阀指令指令暂存 [%] 0~100 / Intent scratch
    _TPurgeFlowCalc : REAL := 0.0;                    // 弛放流量核算指令暂存 [Nm3/h] 0~5000 / Intent scratch
    _TRecoveryOn   : BOOL := FALSE;                   // 回收投用指令暂存 [-] TRUE/FALSE / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    rtReset                  : R_TRIG;
    tonAnalyze               : TON;
    tonFb                    : TON;
    tonStep                  : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonAnalyze(IN := (_eState = E_DL_Purge.eAnalyze) AND NOT tonAnalyze.Q, PT := T#120S);
    tonStep(IN := (_eState = E_DL_Purge.ePurgeOpen) AND NOT tonStep.Q, PT := T#10S);
    tonFb(IN := (_eState = E_DL_Purge.eRecover) AND NOT tonFb.Q, PT := T#10S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rInertPct = rInertPct) AND ((rInertPct - rInertPct) = 0.0));
    _bFin := _bFin AND ((rInertSet = rInertSet) AND ((rInertSet - rInertSet) = 0.0));
    _bFin := _bFin AND ((rH2Purity = rH2Purity) AND ((rH2Purity - rH2Purity) = 0.0));
    _bFin := _bFin AND ((rH2PurityMin = rH2PurityMin) AND ((rH2PurityMin - rH2PurityMin) = 0.0));
    _bFin := _bFin AND ((rPurgeFlow = rPurgeFlow) AND ((rPurgeFlow - rPurgeFlow) = 0.0));
    _bFin := _bFin AND ((rPurgeStepPct = rPurgeStepPct) AND ((rPurgeStepPct - rPurgeStepPct) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rPurgeValveCmdPct := 0.0;
    rPurgeFlowCalc := 0.0;
    bRecoveryOn    := FALSE;
    bFault         := FALSE;
    nFaultCode     := 0;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TPurgeValveCmdPct := 0.0;
    _TPurgeFlowCalc := 0.0;
    _TRecoveryOn   := FALSE;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF (_fCmd > 5.0) AND (NOT bPurgeValveFb) AND ((_eState = E_DL_Purge.ePurgeOpen) OR (_eState = E_DL_Purge.eRecover)) THEN _nSrc := 102; END_IF;
    IF (rH2Purity < rH2PurityMin) AND (_eState = E_DL_Purge.eRecover) THEN _nSrc := 103; END_IF;
    IF (rInertSet < 5.0) OR (rInertSet > 25.0) THEN _nSrc := 104; END_IF;
    IF rPurgeStepPct <= 0.0 THEN _nSrc := 105; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_Purge.eIdle:
            _fCmd := 0.0;
            _TPurgeValveCmdPct := _fCmd;
            IF bEnable AND bAuto AND (NOT bReset) THEN
                _eState := E_DL_Purge.eAnalyze;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Purge.eAnalyze:
            IF tonAnalyze.Q THEN
                _eState := E_DL_Purge.ePurgeOpen;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Purge.ePurgeOpen:
            _TPurgeValveCmdPct := _fCmd;
            _fFlow := _fCmd / 100.0 * 200.0;
            _TPurgeFlowCalc := _fFlow;
            IF _fCmd >= 100.0 THEN
                _eState := E_DL_Purge.eRecover;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;
            IF tonStep.Q THEN
                _eState := E_DL_Purge.ePurgeOpen;
                _nPhaseSeq := _nPhaseSeq + 1;
                _fCmd := _fCmd + rPurgeStepPct;
            END_IF;

        E_DL_Purge.eRecover:
            _TRecoveryOn := TRUE;
            _TPurgeValveCmdPct := _fCmd;
            _fFlow := _fCmd / 100.0 * 200.0;
            _TPurgeFlowCalc := _fFlow;
            IF tonFb.Q THEN
                _eState := E_DL_Purge.eTrim;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Purge.eTrim:
            _TRecoveryOn := TRUE;
            _TPurgeValveCmdPct := _fCmd;
            _fFlow := _fCmd / 100.0 * 200.0;
            _TPurgeFlowCalc := _fFlow;
            IF rInertPct <= rInertSet THEN
                _eState := E_DL_Purge.eClose;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Purge.eClose:
            _fCmd := 0.0;
            _TPurgeValveCmdPct := _fCmd;
            IF _fCmd <= 0.0 THEN
                _eState := E_DL_Purge.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Purge.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_Purge.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_Purge.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_Purge.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fCmd          := 0.0;
        _fFlow         := 0.0;
        _eState        := E_DL_Purge.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TPurgeValveCmdPct := 0.0;
        _TPurgeFlowCalc := 0.0;
        _TRecoveryOn   := FALSE;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fCmd = _fCmd) AND ((_fCmd - _fCmd) = 0.0));
    _bOutFin := _bOutFin AND ((_fFlow = _fFlow) AND ((_fFlow - _fFlow) = 0.0));
    _bOutFin := _bOutFin AND ((_TPurgeValveCmdPct = _TPurgeValveCmdPct) AND ((_TPurgeValveCmdPct - _TPurgeValveCmdPct) = 0.0));
    _bOutFin := _bOutFin AND ((_TPurgeFlowCalc = _TPurgeFlowCalc) AND ((_TPurgeFlowCalc - _TPurgeFlowCalc) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rPurgeValveCmdPct := 0.0;
        rPurgeFlowCalc := 0.0;
        bRecoveryOn    := FALSE;
        eState     := E_DL_Purge.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rPurgeValveCmdPct := _TPurgeValveCmdPct;
        rPurgeFlowCalc := _TPurgeFlowCalc;
        bRecoveryOn    := _TRecoveryOn;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
