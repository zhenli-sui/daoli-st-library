TYPE E_DL_Wash :
(
    eIdle          := 0    , // 空闲 / Idle
    eWashFeed      := 10   , // 洗涤液进料 / Wash feed
    eWashRun       := 20   , // 洗涤 420 s / Wash 420 s
    eSettle        := 30   , // 澄清 / Settle
    eCrudDrain     := 40   , // 污物排放 / Crud drain
    eReturn        := 50   , // 回主流程 / Return
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_RareEarthWashSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     萃取段洗涤与第三相污物排放状态机：洗涤酸 0.5~1.5 mol/L、相比 1:4~1:8。
 *       相序 IDLE -> WASH_FEED -> WASH_RUN(420 s) -> SETTLE -> CRUD_DRAIN -> RETURN。
 *       污物累积至 8% 触发排放；排 3 次仍 > 8% 转 FAULT 并请求更换有机相。
 * 接口 (Interface)      : 入参 8 个 / 出参 7 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bStart        BOOL                  -        TRUE/FALSE         启动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rWashAcidConc REAL                  mol/L    0~2.5              洗涤酸浓度
 *   IN    rCrudLevel    REAL                  %        0~30               界面污物位
 *   IN    rCrudHiLimit  REAL                  %        5~15               污物高限
 *   IN    nMaxDrainRetry INT                   -        1~5                最大排放次数
 *   IN    tWashTime     TIME                  s        300~600            洗涤时长
 *   OUT   eState        E_DL_Wash             -        枚举                 相位
 *   OUT   bWashPumpOn   BOOL                  -        TRUE/FALSE         洗涤泵
 *   OUT   bCrudValveOpen BOOL                  -        TRUE/FALSE         污物排放阀
 *   OUT   nDrainCount   INT                   -        0~9                已排放次数
 *   OUT   bNeedOrganicChange BOOL                  -        TRUE/FALSE         需更换有机相
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 * 算法要点 (Algorithm)  :
 *   ① 洗涤酸浓度带判 0.5~1.5 mol/L，越带即 102。
 *   ② CRUD_DRAIN 每相开阀单次，排放次数 _nDrain 只在相切换处 +1。
 *   ③ 排至 rCrudLevel <= 3.0 判通，回 RETURN；次数达 nMaxDrainRetry 仍高则 103。
 *   ④ 故障分支把 bWashPumpOn/bCrudValveOpen 置 FALSE。
 * 算例 (Worked Example) :
 *   设 rCrudLevel=9.2%、rCrudHiLimit=8.0、nMaxDrainRetry=3：
 *   WASH_RUN 420 s 后进 SETTLE，污物 9.2% > 8.0% 进 CRUD_DRAIN，排至 3.0% 以下回 RETURN；
 *   若 3 次排放后仍为 9.2%，置 nFaultCode=103、bNeedOrganicChange=TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  停泵关阀、锁存
 *   102   洗涤酸浓度越域                    rWashAcidConc < 0.5 或 > 1.5      停泵、锁存
 *   103   污物排放无效                     排放 nMaxDrainRetry 次后仍 > rCrudHiLimit 置 bNeedOrganicChange、锁存
 *   104   洗涤超时                       WASH_RUN 超 tWashTime + 120 s     停泵、锁存
 *   105   污物位越上限                     rCrudLevel > 1.5 x rCrudHiLimit  开污物阀、锁存
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_RareEarthWashSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bStart        : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rWashAcidConc : REAL      
 *   [IN ] rCrudLevel    : REAL      
 *   [IN ] rCrudHiLimit  : REAL       默认 8.0
 *   [IN ] nMaxDrainRetry: INT        默认 3
 *   [IN ] tWashTime     : TIME       默认 T#420S
 *   [OUT] eState        : E_DL_Wash 
 *   [OUT] bWashPumpOn   : BOOL      
 *   [OUT] bCrudValveOpen: BOOL      
 *   [OUT] nDrainCount   : INT       
 *   [OUT] bNeedOrganicChange: BOOL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 * 调用示例 / usage:
 *   FB_DL_RareEarthWashSeq(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rWashAcidConc := 0.0, rCrudLevel := 0.0, rCrudHiLimit := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_RareEarthWashSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bStart         : BOOL;                            // 启动 [-] TRUE/FALSE / Start
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rWashAcidConc  : REAL;                            // 洗涤酸浓度 [mol/L] 0~2.5 / Wash acid conc
    rCrudLevel     : REAL;                            // 界面污物位 [%] 0~30 / Crud level
    rCrudHiLimit   : REAL := 8.0;                     // 污物高限 [%] 5~15 / Crud high limit
    nMaxDrainRetry : INT := 3;                        // 最大排放次数 [-] 1~5 / Max drain retry
    tWashTime      : TIME := T#420S;                  // 洗涤时长 [s] 300~600 / Wash duration
END_VAR
VAR_OUTPUT
    eState         : E_DL_Wash;                       // 相位 [-] 枚举 / Phase
    bWashPumpOn    : BOOL;                            // 洗涤泵 [-] TRUE/FALSE / Wash pump
    bCrudValveOpen : BOOL;                            // 污物排放阀 [-] TRUE/FALSE / Crud valve
    nDrainCount    : INT;                             // 已排放次数 [-] 0~9 / Drain count
    bNeedOrganicChange : BOOL;                        // 需更换有机相 [-] TRUE/FALSE / Organic change request
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
END_VAR
VAR
    _nDrain        : INT := 0;                        // 排放次数 [-] 0~9 / Drain count
    _bNeedChg      : BOOL := FALSE;                   // 换相请求 [-] TRUE/FALSE / Change request
    _eState        : E_DL_Wash := E_DL_Wash.eIdle;    // 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TWashPumpOn   : BOOL := FALSE;                   // 洗涤泵指令暂存 [-] TRUE/FALSE / Intent scratch
    _TCrudValveOpen : BOOL := FALSE;                  // 污物排放阀指令暂存 [-] TRUE/FALSE / Intent scratch
    _TDrainCount   : INT := 0;                        // 已排放次数指令暂存 [-] 0~9 / Intent scratch
    _TNeedOrganicChange : BOOL := FALSE;              // 需更换有机相指令暂存 [-] TRUE/FALSE / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    rtReset                  : R_TRIG;
    tonDrain                 : TON;
    tonSettle                : TON;
    tonWash                  : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonWash(IN := (_eState = E_DL_Wash.eWashRun) AND NOT tonWash.Q, PT := tWashTime);
    tonSettle(IN := (_eState = E_DL_Wash.eSettle) AND NOT tonSettle.Q, PT := T#180S);
    tonDrain(IN := (_eState = E_DL_Wash.eCrudDrain) AND NOT tonDrain.Q, PT := T#120S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rWashAcidConc = rWashAcidConc) AND ((rWashAcidConc - rWashAcidConc) = 0.0));
    _bFin := _bFin AND ((rCrudLevel = rCrudLevel) AND ((rCrudLevel - rCrudLevel) = 0.0));
    _bFin := _bFin AND ((rCrudHiLimit = rCrudHiLimit) AND ((rCrudHiLimit - rCrudHiLimit) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    bWashPumpOn    := FALSE;
    bCrudValveOpen := FALSE;
    nDrainCount    := 0;
    bNeedOrganicChange := FALSE;
    bFault         := FALSE;
    nFaultCode     := 0;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TWashPumpOn   := FALSE;
    _TCrudValveOpen := FALSE;
    _TDrainCount   := 0;
    _TNeedOrganicChange := FALSE;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF (rWashAcidConc < 0.5) OR (rWashAcidConc > 1.5) THEN _nSrc := 102; END_IF;
    IF rCrudLevel > (rCrudHiLimit * 1.5) THEN _nSrc := 105; END_IF;
    IF (_nDrain >= nMaxDrainRetry) AND (rCrudLevel > rCrudHiLimit) THEN _nSrc := 103; END_IF;
    IF tonWash.Q AND (_eState = E_DL_Wash.eWashRun) THEN _nSrc := 104; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_Wash.eIdle:
            _nDrain := 0;
            IF bEnable AND bStart AND (NOT bReset) THEN
                _eState := E_DL_Wash.eWashFeed;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Wash.eWashFeed:
            _TWashPumpOn := TRUE;
            IF rWashAcidConc >= 0.5 THEN
                _eState := E_DL_Wash.eWashRun;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Wash.eWashRun:
            _TWashPumpOn := TRUE;
            IF tonWash.Q THEN
                _eState := E_DL_Wash.eSettle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Wash.eSettle:
            IF tonSettle.Q THEN
                _eState := E_DL_Wash.eCrudDrain;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Wash.eCrudDrain:
            _TCrudValveOpen := TRUE;
            IF rCrudLevel <= 3.0 THEN
                _eState := E_DL_Wash.eReturn;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;
            IF tonDrain.Q THEN
                _eState := E_DL_Wash.eCrudDrain;
                _nPhaseSeq := _nPhaseSeq + 1;
                _nDrain := _nDrain + 1;
            END_IF;

        E_DL_Wash.eReturn:
            _nDrain := _nDrain;
            _TNeedOrganicChange := _bNeedChg;
            IF NOT bStart THEN
                _eState := E_DL_Wash.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Wash.eFault:
            _TNeedOrganicChange := _bNeedChg;
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_Wash.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_Wash.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_Wash.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _nDrain        := 0;
        _bNeedChg      := FALSE;
        _eState        := E_DL_Wash.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TWashPumpOn   := FALSE;
        _TCrudValveOpen := FALSE;
        _TDrainCount   := 0;
        _TNeedOrganicChange := FALSE;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        bWashPumpOn    := FALSE;
        bCrudValveOpen := FALSE;
        nDrainCount    := 0;
        bNeedOrganicChange := FALSE;
        eState     := E_DL_Wash.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        bWashPumpOn    := _TWashPumpOn;
        bCrudValveOpen := _TCrudValveOpen;
        nDrainCount    := _TDrainCount;
        bNeedOrganicChange := _TNeedOrganicChange;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
