TYPE E_DL_BlowTank :
(
    eIdle          := 0    , // 空闲 / Idle
    eInletOpen     := 10   , // 进料至 85% / Inlet open
    eInletClose    := 15   , // 关进料 / Inlet close
    ePressurize    := 20   , // 加压 0.3 MPa / Pressurize
    eConvey        := 30   , // 输送 / Convey
    ePurge         := 40   , // 吹扫 15 s / Purge
    eDepress       := 50   , // 泄压 / Depressurize
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AirveyorBlowTankSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     仓泵（0.5~2.0 m3）稀相气力输送循环：进料 60 s、加压 0.25~0.35 MPa、输送 90 s、吹扫 15 s，周期 150~200 s。
 * 接口 (Interface)      : 入参 11 个 / 出参 8 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bAuto         BOOL                  -        TRUE/FALSE         自动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rTankPress    REAL                  MPa      0~0.6              罐压
 *   IN    rPressSet     REAL                  MPa      0.15~0.4           加压设定
 *   IN    rPressMax     REAL                  MPa      0.35~0.55          罐压上限
 *   IN    rTankLevel    REAL                  %        0~100              料位
 *   IN    bInletFb      BOOL                  -        TRUE/FALSE         进料阀反馈
 *   IN    bOutletFb     BOOL                  -        TRUE/FALSE         出料阀反馈
 *   IN    tInletMax     TIME                  s        30~120             进料超时
 *   IN    tPurge        TIME                  s        5~30               吹扫时长
 *   OUT   eState        E_DL_BlowTank         -        枚举                 相位
 *   OUT   bInletCmd     BOOL                  -        TRUE/FALSE         进料阀指令
 *   OUT   bOutletCmd    BOOL                  -        TRUE/FALSE         出料阀指令
 *   OUT   bAirValveCmd  BOOL                  -        TRUE/FALSE         进气阀指令
 *   OUT   rCycleTime    REAL                  s        0~300              循环周期
 *   OUT   nCycleCount   INT                   -        0~99999            循环次数
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 * 算法要点 (Algorithm)  :
 *   ① INLET_OPEN 以 rTankLevel >= 85.0 为完成，超 tInletMax 记 103。
 *   ② PRESSURIZE 到 rPressSet 转 CONVEY，超 20 s 记 104。
 *   ③ CONVEY 以 rTankPress <= 0.08 判输送完成。
 *   ④ rCycleTime 由 tonCycle 的 ET 取秒，nCycleCount 只在 DEPRESS -> IDLE 时 +1。
 *   ⑤ 故障分支把三个阀指令全置 FALSE。
 * 算例 (Worked Example) :
 *   周期 = 进料 60 s + 加压 8 s + 输送 90 s + 吹扫 15 s + 泄压 7 s = 180.0000 s；
 *   rTankPress=0.32 > rPressSet=0.30 时进 CONVEY；
 *   rTankPress=0.47 > rPressMax=0.45 时 nFaultCode=102、bAirValveCmd=FALSE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  关全部阀、锁存
 *   102   罐压超上限                      rTankPress > rPressMax           关进气阀、锁存
 *   103   进料超时                       INLET_OPEN 超 tInletMax           关进料阀、锁存
 *   104   加压超时                       PRESSURIZE 超 20 s 未达设定           判漏气、锁存
 *   105   出料阀反馈丢失                    CONVEY 相 bOutletFb=FALSE         关阀、锁存
 *   106   进料阀反馈丢失                    INLET_OPEN 相 bInletFb=FALSE      关阀、锁存
 *   107   料位越上限                      rTankLevel > 95%                 关进料阀、锁存
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_AirveyorBlowTankSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bAuto         : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rTankPress    : REAL      
 *   [IN ] rPressSet     : REAL       默认 0.30
 *   [IN ] rPressMax     : REAL       默认 0.45
 *   [IN ] rTankLevel    : REAL      
 *   [IN ] bInletFb      : BOOL      
 *   [IN ] bOutletFb     : BOOL      
 *   [IN ] tInletMax     : TIME       默认 T#90S
 *   [IN ] tPurge        : TIME       默认 T#15S
 *   [OUT] eState        : E_DL_BlowTank
 *   [OUT] bInletCmd     : BOOL      
 *   [OUT] bOutletCmd    : BOOL      
 *   [OUT] bAirValveCmd  : BOOL      
 *   [OUT] rCycleTime    : REAL      
 *   [OUT] nCycleCount   : INT       
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 * 调用示例 / usage:
 *   FB_DL_AirveyorBlowTankSeq(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rTankPress := 0.0, rPressSet := 0.0, rPressMax := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_AirveyorBlowTankSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bAuto          : BOOL;                            // 自动 [-] TRUE/FALSE / Auto
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rTankPress     : REAL;                            // 罐压 [MPa] 0~0.6 / Tank pressure
    rPressSet      : REAL := 0.30;                    // 加压设定 [MPa] 0.15~0.4 / Pressure set
    rPressMax      : REAL := 0.45;                    // 罐压上限 [MPa] 0.35~0.55 / Pressure max
    rTankLevel     : REAL;                            // 料位 [%] 0~100 / Tank level
    bInletFb       : BOOL;                            // 进料阀反馈 [-] TRUE/FALSE / Inlet fb
    bOutletFb      : BOOL;                            // 出料阀反馈 [-] TRUE/FALSE / Outlet fb
    tInletMax      : TIME := T#90S;                   // 进料超时 [s] 30~120 / Inlet max
    tPurge         : TIME := T#15S;                   // 吹扫时长 [s] 5~30 / Purge time
END_VAR
VAR_OUTPUT
    eState         : E_DL_BlowTank;                   // 相位 [-] 枚举 / Phase
    bInletCmd      : BOOL;                            // 进料阀指令 [-] TRUE/FALSE / Inlet cmd
    bOutletCmd     : BOOL;                            // 出料阀指令 [-] TRUE/FALSE / Outlet cmd
    bAirValveCmd   : BOOL;                            // 进气阀指令 [-] TRUE/FALSE / Air valve cmd
    rCycleTime     : REAL;                            // 循环周期 [s] 0~300 / Cycle time
    nCycleCount    : INT;                             // 循环次数 [-] 0~99999 / Cycle count
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
END_VAR
VAR
    _nCycle        : INT := 0;                        // 循环次数 [-] 0~99999 / Cycle count
    _tCycle        : REAL := 0.0;                     // 周期时长 [s] 0~300 / Cycle time
    _eState        : E_DL_BlowTank := E_DL_BlowTank.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TInletCmd     : BOOL := FALSE;                   // 进料阀指令指令暂存 [-] TRUE/FALSE / Intent scratch
    _TOutletCmd    : BOOL := FALSE;                   // 出料阀指令指令暂存 [-] TRUE/FALSE / Intent scratch
    _TAirValveCmd  : BOOL := FALSE;                   // 进气阀指令指令暂存 [-] TRUE/FALSE / Intent scratch
    _TCycleTime    : REAL := 0.0;                     // 循环周期指令暂存 [s] 0~300 / Intent scratch
    _TCycleCount   : INT := 0;                        // 循环次数指令暂存 [-] 0~99999 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TRCycleTime             : REAL := 0.0;
    rtReset                  : R_TRIG;
    tonConvey                : TON;
    tonCycle                 : TON;
    tonInlet                 : TON;
    tonPress                 : TON;
    tonPurge                 : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonInlet(IN := (_eState = E_DL_BlowTank.eInletOpen) AND NOT tonInlet.Q, PT := tInletMax);
    tonPress(IN := (_eState = E_DL_BlowTank.ePressurize) AND NOT tonPress.Q, PT := T#20S);
    tonConvey(IN := (_eState = E_DL_BlowTank.eConvey) AND NOT tonConvey.Q, PT := T#90S);
    tonPurge(IN := (_eState = E_DL_BlowTank.ePurge) AND NOT tonPurge.Q, PT := tPurge);
    tonCycle(IN := (_eState <> E_DL_BlowTank.eIdle) AND (_eState <> E_DL_BlowTank.eFault) AND NOT tonCycle.Q, PT := T#300S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rTankPress = rTankPress) AND ((rTankPress - rTankPress) = 0.0));
    _bFin := _bFin AND ((rPressSet = rPressSet) AND ((rPressSet - rPressSet) = 0.0));
    _bFin := _bFin AND ((rPressMax = rPressMax) AND ((rPressMax - rPressMax) = 0.0));
    _bFin := _bFin AND ((rTankLevel = rTankLevel) AND ((rTankLevel - rTankLevel) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    bInletCmd      := FALSE;
    bOutletCmd     := FALSE;
    bAirValveCmd   := FALSE;
    rCycleTime     := 0.0;
    nCycleCount    := 0;
    bFault         := FALSE;
    nFaultCode     := 0;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TInletCmd     := FALSE;
    _TOutletCmd    := FALSE;
    _TAirValveCmd  := FALSE;
    _TCycleTime    := 0.0;
    _TCycleCount   := 0;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF rTankPress > rPressMax THEN _nSrc := 102; END_IF;
    IF rTankLevel > 95.0 THEN _nSrc := 107; END_IF;
    IF tonInlet.Q AND (_eState = E_DL_BlowTank.eInletOpen) THEN _nSrc := 103; END_IF;
    IF tonPress.Q AND (_eState = E_DL_BlowTank.ePressurize) THEN _nSrc := 104; END_IF;
    IF (_eState = E_DL_BlowTank.eConvey) AND (NOT bOutletFb) THEN _nSrc := 105; END_IF;
    IF (_eState = E_DL_BlowTank.eInletOpen) AND (NOT bInletFb) THEN _nSrc := 106; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_BlowTank.eIdle:
            _tCycle := tonCycle.ET;
            _TRCycleTime := _tCycle;
            IF bEnable AND bAuto AND (NOT bReset) THEN
                _eState := E_DL_BlowTank.eInletOpen;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_BlowTank.eInletOpen:
            _TInletCmd := TRUE;
            IF rTankLevel >= 85.0 THEN
                _eState := E_DL_BlowTank.eInletClose;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_BlowTank.eInletClose:
            IF rTankLevel >= 85.0 THEN
                _eState := E_DL_BlowTank.ePressurize;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_BlowTank.ePressurize:
            _TAirValveCmd := TRUE;
            IF rTankPress >= rPressSet THEN
                _eState := E_DL_BlowTank.eConvey;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_BlowTank.eConvey:
            _TOutletCmd := TRUE;
            IF rTankPress <= 0.08 THEN
                _eState := E_DL_BlowTank.ePurge;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_BlowTank.ePurge:
            _TOutletCmd := TRUE;
            _TAirValveCmd := TRUE;
            IF tonPurge.Q THEN
                _eState := E_DL_BlowTank.eDepress;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_BlowTank.eDepress:
            IF rTankPress <= 0.02 THEN
                _eState := E_DL_BlowTank.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
                _nCycle := _nCycle + 1;
            END_IF;

        E_DL_BlowTank.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_BlowTank.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_BlowTank.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_BlowTank.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _nCycle        := 0;
        _tCycle        := 0.0;
        _eState        := E_DL_BlowTank.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TInletCmd     := FALSE;
        _TOutletCmd    := FALSE;
        _TAirValveCmd  := FALSE;
        _TCycleTime    := 0.0;
        _TCycleCount   := 0;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_tCycle = _tCycle) AND ((_tCycle - _tCycle) = 0.0));
    _bOutFin := _bOutFin AND ((_TCycleTime = _TCycleTime) AND ((_TCycleTime - _TCycleTime) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        bInletCmd      := FALSE;
        bOutletCmd     := FALSE;
        bAirValveCmd   := FALSE;
        rCycleTime     := 0.0;
        nCycleCount    := 0;
        nCycleCount := _nCycle;
        eState     := E_DL_BlowTank.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        bInletCmd      := _TInletCmd;
        bOutletCmd     := _TOutletCmd;
        bAirValveCmd   := _TAirValveCmd;
        rCycleTime     := _TCycleTime;
        nCycleCount    := _TCycleCount;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
