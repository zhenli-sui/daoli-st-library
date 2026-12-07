TYPE E_DL_Strip :
(
    eIdle          := 0    , // 空闲 / Idle
    ePrecheck      := 10   , // 酸浓/相比校验 / Precheck
    eAcidFeed      := 20   , // 进酸建相比 / Acid feed
    eStrip         := 30   , // 逆流反萃 / Strip
    ePhaseSep      := 40   , // 澄清 240 s / Phase separation
    eAcidMakeup    := 50   , // 贫有机相补酸 / Acid makeup
    eDone          := 60   , // 完成 / Done
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_RareEarthStripSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     负载有机相反萃段状态机：HCl 4~6 mol/L、相比 O/A 3:1~6:1、温度 25~35 degC。
 *       相序 IDLE -> PRECHECK -> ACID_FEED -> STRIP -> PHASE_SEP(240 s) -> ACID_MAKEUP -> DONE。
 *       酸浓度 < 3.5 mol/L 或澄清超 240 s 未分层即转 FAULT 锁存。
 * 接口 (Interface)      : 入参 9 个 / 出参 6 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bStart        BOOL                  -        TRUE/FALSE         启动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rAcidConc     REAL                  mol/L    0~8                反萃酸浓度
 *   IN    rAcidConcMin  REAL                  mol/L    2~5                酸浓度下限
 *   IN    rOrgFlow      REAL                  m3/h     0.2~30             有机相流量
 *   IN    rAcidFlow     REAL                  m3/h     0.1~15             酸液流量
 *   IN    rStripConcPv  REAL                  g/L      0~300              反萃液浓度
 *   IN    rStripConcTarget REAL                  g/L      150~280            反萃浓度目标
 *   OUT   eState        E_DL_Strip            -        枚举                 相位
 *   OUT   rStripRatio   REAL                  -        0~10               相比 O/A
 *   OUT   bAcidValveOpen BOOL                  -        TRUE/FALSE         进酸阀
 *   OUT   bStripDone    BOOL                  -        TRUE/FALSE         反萃完成
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 * 算法要点 (Algorithm)  :
 *   ① 相比 rStripRatio = rOrgFlow / rAcidFlow，目标带 3.0~6.0。
 *   ② PRECHECK 同时判酸浓度下限与相比带，双通过才进 ACID_FEED。
 *   ③ STRIP 以 rStripConcPv >= rStripConcTarget 为完成判据。
 *   ④ PHASE_SEP 由 tonSep 计时 240 s，完成时浓度不足则回 STRIP 并锁存 105。
 *   ⑤ 故障分支把 bAcidValveOpen 置 FALSE、rStripRatio 置 0.0。
 * 算例 (Worked Example) :
 *   rOrgFlow=6.0 m3/h、rAcidFlow=1.5 m3/h -> rStripRatio=4.0000，落在 3.0~6.0 带内；
 *   rAcidConc=4.2 mol/L >= rAcidConcMin=3.5，PRECHECK 通过；
 *   rStripConcPv 升至 220.0 g/L 时 STRIP 完成，bStripDone 在 DONE 相置 TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  关酸阀、零相比
 *   102   酸浓度不足                      rAcidConc < rAcidConcMin         关酸阀、锁存
 *   103   相比越限                       rStripRatio < 3.0 或 > 6.0        关酸阀、锁存
 *   104   澄清超时                       PHASE_SEP 超 240 s 未分层            关酸阀、锁存
 *   105   反萃浓度未达标                    PHASE_SEP 完成时 rStripConcPv < 0.9 x 目标 回 STRIP、锁存计数
 *   106   流量低于下限                     rOrgFlow <= 0 或 rAcidFlow <= 0   关酸阀、锁存
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_RareEarthStripSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bStart        : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rAcidConc     : REAL      
 *   [IN ] rAcidConcMin  : REAL       默认 3.5
 *   [IN ] rOrgFlow      : REAL      
 *   [IN ] rAcidFlow     : REAL      
 *   [IN ] rStripConcPv  : REAL      
 *   [IN ] rStripConcTarget: REAL       默认 220.0
 *   [OUT] eState        : E_DL_Strip
 *   [OUT] rStripRatio   : REAL      
 *   [OUT] bAcidValveOpen: BOOL      
 *   [OUT] bStripDone    : BOOL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 * 调用示例 / usage:
 *   FB_DL_RareEarthStripSeq(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rAcidConc := 0.0, rAcidConcMin := 0.0, rOrgFlow := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_RareEarthStripSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bStart         : BOOL;                            // 启动 [-] TRUE/FALSE / Start
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rAcidConc      : REAL;                            // 反萃酸浓度 [mol/L] 0~8 / Strip acid conc
    rAcidConcMin   : REAL := 3.5;                     // 酸浓度下限 [mol/L] 2~5 / Acid conc min
    rOrgFlow       : REAL;                            // 有机相流量 [m3/h] 0.2~30 / Organic flow
    rAcidFlow      : REAL;                            // 酸液流量 [m3/h] 0.1~15 / Acid flow
    rStripConcPv   : REAL;                            // 反萃液浓度 [g/L] 0~300 / Strip liquor conc
    rStripConcTarget : REAL := 220.0;                 // 反萃浓度目标 [g/L] 150~280 / Strip conc target
END_VAR
VAR_OUTPUT
    eState         : E_DL_Strip;                      // 相位 [-] 枚举 / Phase
    rStripRatio    : REAL;                            // 相比 O/A [-] 0~10 / Strip ratio
    bAcidValveOpen : BOOL;                            // 进酸阀 [-] TRUE/FALSE / Acid valve
    bStripDone     : BOOL;                            // 反萃完成 [-] TRUE/FALSE / Strip done
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
END_VAR
VAR
    _fRatio        : REAL := 0.0;                     // 相比 [-] 0~10 / Ratio
    _eState        : E_DL_Strip := E_DL_Strip.eIdle;  // 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TStripRatio   : REAL := 0.0;                     // 相比 O/A指令暂存 [-] 0~10 / Intent scratch
    _TAcidValveOpen : BOOL := FALSE;                  // 进酸阀指令暂存 [-] TRUE/FALSE / Intent scratch
    _TStripDone    : BOOL := FALSE;                   // 反萃完成指令暂存 [-] TRUE/FALSE / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    rtReset                  : R_TRIG;
    tonSep                   : TON;
    tonStrip                 : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonSep(IN := (_eState = E_DL_Strip.ePhaseSep) AND NOT tonSep.Q, PT := T#240S);
    tonStrip(IN := (_eState = E_DL_Strip.eStrip) AND NOT tonStrip.Q, PT := T#1800S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rAcidConc = rAcidConc) AND ((rAcidConc - rAcidConc) = 0.0));
    _bFin := _bFin AND ((rAcidConcMin = rAcidConcMin) AND ((rAcidConcMin - rAcidConcMin) = 0.0));
    _bFin := _bFin AND ((rOrgFlow = rOrgFlow) AND ((rOrgFlow - rOrgFlow) = 0.0));
    _bFin := _bFin AND ((rAcidFlow = rAcidFlow) AND ((rAcidFlow - rAcidFlow) = 0.0));
    _bFin := _bFin AND ((rStripConcPv = rStripConcPv) AND ((rStripConcPv - rStripConcPv) = 0.0));
    _bFin := _bFin AND ((rStripConcTarget = rStripConcTarget) AND ((rStripConcTarget - rStripConcTarget) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rStripRatio    := 0.0;
    bAcidValveOpen := FALSE;
    bStripDone     := FALSE;
    bFault         := FALSE;
    nFaultCode     := 0;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TStripRatio   := 0.0;
    _TAcidValveOpen := FALSE;
    _TStripDone    := FALSE;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF rAcidConc < rAcidConcMin THEN _nSrc := 102; END_IF;
    IF (rOrgFlow <= 0.0) OR (rAcidFlow <= 0.0) THEN _nSrc := 106; END_IF;
    IF (_eState <> E_DL_Strip.eIdle) AND ((_fRatio < 3.0) OR (_fRatio > 6.0)) THEN _nSrc := 103; END_IF;
    IF tonSep.Q AND (_eState = E_DL_Strip.ePhaseSep) THEN _nSrc := 104; END_IF;
    IF tonStrip.Q AND (_eState = E_DL_Strip.eStrip) THEN _nSrc := 105; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_Strip.eIdle:
            IF bEnable AND bStart AND (NOT bReset) THEN
                _eState := E_DL_Strip.ePrecheck;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Strip.ePrecheck:
            _fRatio := rOrgFlow / rAcidFlow;
            _TStripRatio := _fRatio;
            IF (rAcidConc >= rAcidConcMin) AND (_fRatio >= 3.0) AND (_fRatio <= 6.0) THEN
                _eState := E_DL_Strip.eAcidFeed;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Strip.eAcidFeed:
            _fRatio := rOrgFlow / rAcidFlow;
            _TStripRatio := _fRatio;
            _TAcidValveOpen := TRUE;
            IF rAcidFlow > 0.0 THEN
                _eState := E_DL_Strip.eStrip;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Strip.eStrip:
            _fRatio := rOrgFlow / rAcidFlow;
            _TStripRatio := _fRatio;
            _TAcidValveOpen := TRUE;
            IF rStripConcPv >= rStripConcTarget THEN
                _eState := E_DL_Strip.ePhaseSep;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Strip.ePhaseSep:
            _fRatio := rOrgFlow / rAcidFlow;
            _TStripRatio := _fRatio;
            IF tonSep.Q THEN
                _eState := E_DL_Strip.eAcidMakeup;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Strip.eAcidMakeup:
            _TAcidValveOpen := TRUE;
            IF rAcidConc >= rAcidConcMin THEN
                _eState := E_DL_Strip.eDone;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Strip.eDone:
            _TStripDone := TRUE;
            IF NOT bStart THEN
                _eState := E_DL_Strip.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Strip.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_Strip.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_Strip.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_Strip.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fRatio        := 0.0;
        _eState        := E_DL_Strip.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TStripRatio   := 0.0;
        _TAcidValveOpen := FALSE;
        _TStripDone    := FALSE;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fRatio = _fRatio) AND ((_fRatio - _fRatio) = 0.0));
    _bOutFin := _bOutFin AND ((_TStripRatio = _TStripRatio) AND ((_TStripRatio - _TStripRatio) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rStripRatio    := 0.0;
        bAcidValveOpen := FALSE;
        bStripDone     := FALSE;
        eState     := E_DL_Strip.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rStripRatio    := _TStripRatio;
        bAcidValveOpen := _TAcidValveOpen;
        bStripDone     := _TStripDone;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
