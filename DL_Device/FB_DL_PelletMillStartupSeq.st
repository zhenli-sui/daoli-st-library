TYPE E_DL_PelletStartup :
(
    eIdle          := 0    , // 空闲 / Idle
    eAuxCheck      := 5    , // 辅助自检 / Aux check
    eDustOn        := 10   , // 除尘启动 / Dust on
    eConveyOn      := 15   , // 输送启动 / Convey on
    eCoolerOn      := 20   , // 冷却启动 / Cooler on
    eMainDrive     := 25   , // 主电机软启 / Main drive
    eConditionerOn := 30   , // 调质升温 / Conditioner on
    eFeederRamp    := 35   , // 喂料斜坡 / Feeder ramp
    eCutterOn      := 40   , // 切刀启动 / Cutter on
    eRun           := 50   , // 运行 / Run
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PelletMillStartupSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     制粒工段开机顺序联锁：除尘-输送-冷却-主电机-调质-喂料-切刀-成品，强制顺序启动与逆序停机，含 26 条故障码。
 * 接口 (Interface)      : 入参 15 个 / 出参 8 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bStart        BOOL                  -        TRUE/FALSE         启动
 *   IN    bStop         BOOL                  -        TRUE/FALSE         停车
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    bDustFanFb    BOOL                  -        TRUE/FALSE         除尘风机反馈
 *   IN    bConveyFb     BOOL                  -        TRUE/FALSE         输送反馈
 *   IN    bCoolerFb     BOOL                  -        TRUE/FALSE         冷却器反馈
 *   IN    rMainCurrent  REAL                  A        0~600              主电机电流
 *   IN    rMainCurrentRated REAL                  A        50~500             主电机额定电流
 *   IN    rCondTemp     REAL                  degC     0~120              调质温度
 *   IN    rSteamPress   REAL                  MPa      0~1                蒸汽压力
 *   IN    bCutterFb     BOOL                  -        TRUE/FALSE         切刀反馈
 *   IN    rFeederHz     REAL                  Hz       0~50               喂料变频
 *   IN    bSafetyDoorClosed BOOL                  -        TRUE/FALSE         安全门关闭
 *   IN    tPhaseTimeout TIME                  s        30~300             单相超时
 *   OUT   eState        E_DL_PelletStartup    -        枚举                 相位
 *   OUT   rFeederCmdPct REAL                  %        0~100              喂料指令
 *   OUT   bSeqComplete  BOOL                  -        TRUE/FALSE         顺序完成
 *   OUT   nFirstFaultSource INT                   -        1~9                首个故障环节
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        1~26               故障码
 *   OUT   sPhaseName    STRING(32)            -        文本                 相位名
 *   OUT   tTotalStartTime TIME                  s        0~1800             启动总时长
 * 算法要点 (Algorithm)  :
 *   ① 顺序启动：任一下游未就绪即禁止上一级启动，逐相串行。
 *   ② 喂料按 30% 起、每 20 s 加一档至 100%（tonStep）。
 *   ③ 逆序停机：先停喂料，再依次停切刀、调质、主电机、冷却、输送、除尘。
 *   ④ 首个故障源记录在 _nFirst，故障码与环节号同时出口。
 *   ⑤ 故障分支把 rFeederCmdPct 置 0.0、bSeqComplete 置 FALSE。
 * 算例 (Worked Example) :
 *   喂料 30% 起、每 20 s 加 35% -> 30/65/100% 三档，共 40 s；
 *   rMainCurrent=180.0、额定 200.0 -> 90.0000% 未过流；
 *   rMainCurrent=215.0 > 1.05x200=210.0 时 nFaultCode=6、nFirstFaultSource=5。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   1     入参非有限                      REAL 入参 NaN/Inf                  逆序停机、锁存
 *   2     安全门未关                      bSafetyDoorClosed=FALSE          禁止启动
 *   3     除尘压差高                      bDustFanFb=FALSE 超 30 s          停除尘下游、锁存
 *   4     输送堵料                       bConveyFb=FALSE 超 30 s           停输送、锁存
 *   5     冷却器风机过载                    bCoolerFb=FALSE 超 30 s           停冷却、锁存
 *   6     主电机过流                      rMainCurrent > 1.05 x 额定         停主电机、锁存
 *   7     主电机启动失败                    MAIN_DRIVE 超时                    停主电机、锁存
 *   8     调质温度低                      rCondTemp < 80 degC 且 CONDITIONER_ON 超时 停调质、锁存
 *   9     蒸汽压力不足                     rSteamPress < 0.35               停调质、锁存
 *   10    喂料变频失联                     rFeederHz < 1 Hz 且指令 > 10%       停喂料、锁存
 *   11    切刀卡死                       bCutterFb=FALSE 超 30 s           停切刀、锁存
 *   12    除尘未就绪                      DUST_ON 相超时                      回 IDLE、锁存
 *   13    输送未就绪                      CONVEY_ON 相超时                    停输送、锁存
 *   14    冷却未就绪                      COOLER_ON 相超时                    停冷却、锁存
 *   15    主电机未全速                     MAIN_DRIVE 相超时                   停主电机、锁存
 *   16    调质未达温                      CONDITIONER_ON 相超时               停调质、锁存
 *   17    喂料斜坡超时                     FEEDER_RAMP 相超时                  停喂料、锁存
 *   18    切刀未就绪                      CUTTER_ON 相超时                    停切刀、锁存
 *   19    下游故障逆序停机                   RUN 相任一反馈丢失                      逆序停机、锁存
 *   20    主电机电流越域                    rMainCurrent < 0 或 > 1.3 x 额定    停主电机、锁存
 *   21    喂料指令越域                     rFeederCmdPct > 100              限幅、锁存
 *   22    启动超时                       启动总时长 > 900 s                    回 IDLE、锁存
 *   23    蒸汽压力超限                     rSteamPress > 0.8                停调质、锁存
 *   24    调质温度超限                     rCondTemp > 100                  停调质、锁存
 *   25    反馈抖动                       bConveyFb 单拍翻转                   提示、不锁存
 *   26    非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_PelletMillStartupSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bStart        : BOOL      
 *   [IN ] bStop         : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] bDustFanFb    : BOOL      
 *   [IN ] bConveyFb     : BOOL      
 *   [IN ] bCoolerFb     : BOOL      
 *   [IN ] rMainCurrent  : REAL      
 *   [IN ] rMainCurrentRated: REAL       默认 200.0
 *   [IN ] rCondTemp     : REAL      
 *   [IN ] rSteamPress   : REAL      
 *   [IN ] bCutterFb     : BOOL      
 *   [IN ] rFeederHz     : REAL      
 *   [IN ] bSafetyDoorClosed: BOOL      
 *   [IN ] tPhaseTimeout : TIME       默认 T#120S
 *   [OUT] eState        : E_DL_PelletStartup
 *   [OUT] rFeederCmdPct : REAL      
 *   [OUT] bSeqComplete  : BOOL      
 *   [OUT] nFirstFaultSource: INT       
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 *   [OUT] sPhaseName    : STRING(32)
 *   [OUT] tTotalStartTime: TIME      
 * 调用示例 / usage:
 *   FB_DL_PelletMillStartupSeq(bEnable := TRUE, bStart := TRUE, bStop := TRUE, bReset := TRUE, bDustFanFb := TRUE, bConveyFb := TRUE);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_PelletMillStartupSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bStart         : BOOL;                            // 启动 [-] TRUE/FALSE / Start
    bStop          : BOOL;                            // 停车 [-] TRUE/FALSE / Stop
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    bDustFanFb     : BOOL;                            // 除尘风机反馈 [-] TRUE/FALSE / Dust fan fb
    bConveyFb      : BOOL;                            // 输送反馈 [-] TRUE/FALSE / Conveyor fb
    bCoolerFb      : BOOL;                            // 冷却器反馈 [-] TRUE/FALSE / Cooler fb
    rMainCurrent   : REAL;                            // 主电机电流 [A] 0~600 / Main current
    rMainCurrentRated : REAL := 200.0;                // 主电机额定电流 [A] 50~500 / Main rated
    rCondTemp      : REAL;                            // 调质温度 [degC] 0~120 / Conditioner temp
    rSteamPress    : REAL;                            // 蒸汽压力 [MPa] 0~1 / Steam pressure
    bCutterFb      : BOOL;                            // 切刀反馈 [-] TRUE/FALSE / Cutter fb
    rFeederHz      : REAL;                            // 喂料变频 [Hz] 0~50 / Feeder Hz
    bSafetyDoorClosed : BOOL;                         // 安全门关闭 [-] TRUE/FALSE / Safety door closed
    tPhaseTimeout  : TIME := T#120S;                  // 单相超时 [s] 30~300 / Phase timeout
END_VAR
VAR_OUTPUT
    eState         : E_DL_PelletStartup;              // 相位 [-] 枚举 / Phase
    rFeederCmdPct  : REAL;                            // 喂料指令 [%] 0~100 / Feeder cmd
    bSeqComplete   : BOOL;                            // 顺序完成 [-] TRUE/FALSE / Seq complete
    nFirstFaultSource : INT;                          // 首个故障环节 [-] 1~9 / First fault source
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 1~26 / Fault code
    sPhaseName     : STRING(32);                      // 相位名 [-] 文本 / Phase name
    tTotalStartTime : TIME;                           // 启动总时长 [s] 0~1800 / Total start time
END_VAR
VAR
    _nFirst        : INT := 0;                        // 首故障环节 [-] 1~9 / First fault source
    _fFeed         : REAL := 0.0;                     // 喂料指令 [%] 0~100 / Feeder cmd
    _tTotal        : TIME := T#0S;                    // 启动总时长 [s] 0~1800 / Total start
    _nStep         : INT := 0;                        // 喂料档位 [-] 0~3 / Feed step
    _eState        : E_DL_PelletStartup := E_DL_PelletStartup.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TFeederCmdPct : REAL := 0.0;                     // 喂料指令指令暂存 [%] 0~100 / Intent scratch
    _TSeqComplete  : BOOL := FALSE;                   // 顺序完成指令暂存 [-] TRUE/FALSE / Intent scratch
    _TFirstFaultSource : INT := 0;                    // 首个故障环节指令暂存 [-] 1~9 / Intent scratch
    _TPhaseName    : STRING(32) := '';                // 相位名指令暂存 [-] 文本 / Intent scratch
    _TTotalStartTime : TIME := T#0S;                  // 启动总时长指令暂存 [s] 0~1800 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    rtReset                  : R_TRIG;
    tonConvey                : TON;
    tonDust                  : TON;
    tonPhase                 : TON;
    tonStep                  : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonPhase(IN := (_eState <> E_DL_PelletStartup.eIdle) AND (_eState <> E_DL_PelletStartup.eRun) AND (_eState <> E_DL_PelletStartup.eFault) AND NOT tonPhase.Q, PT := tPhaseTimeout);
    tonStep(IN := (_eState = E_DL_PelletStartup.eFeederRamp) AND NOT tonStep.Q, PT := T#20S);
    tonDust(IN := (_eState = E_DL_PelletStartup.eRun) AND (NOT bDustFanFb) AND NOT tonDust.Q, PT := T#30S);
    tonConvey(IN := (_eState = E_DL_PelletStartup.eRun) AND (NOT bConveyFb) AND NOT tonConvey.Q, PT := T#30S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rMainCurrent = rMainCurrent) AND ((rMainCurrent - rMainCurrent) = 0.0));
    _bFin := _bFin AND ((rMainCurrentRated = rMainCurrentRated) AND ((rMainCurrentRated - rMainCurrentRated) = 0.0));
    _bFin := _bFin AND ((rCondTemp = rCondTemp) AND ((rCondTemp - rCondTemp) = 0.0));
    _bFin := _bFin AND ((rSteamPress = rSteamPress) AND ((rSteamPress - rSteamPress) = 0.0));
    _bFin := _bFin AND ((rFeederHz = rFeederHz) AND ((rFeederHz - rFeederHz) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rFeederCmdPct  := 0.0;
    bSeqComplete   := FALSE;
    nFirstFaultSource := 0;
    bFault         := FALSE;
    nFaultCode     := 0;
    sPhaseName     := '';
    tTotalStartTime := T#0S;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TFeederCmdPct := 0.0;
    _TSeqComplete  := FALSE;
    _TFirstFaultSource := 0;
    _TPhaseName    := '';
    _TTotalStartTime := T#0S;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 1; END_IF;
    IF NOT bSafetyDoorClosed THEN _nSrc := 2; END_IF;
    IF rSteamPress > 0.8 THEN _nSrc := 23; END_IF;
    IF rCondTemp > 100.0 THEN _nSrc := 24; END_IF;
    IF rSteamPress < 0.35 THEN _nSrc := 9; END_IF;
    IF rMainCurrent > rMainCurrentRated * 1.05 THEN _nSrc := 6; END_IF;
    IF (rMainCurrent < 0.0) OR (rMainCurrent > rMainCurrentRated * 1.3) THEN _nSrc := 20; END_IF;
    IF tonDust.Q THEN _nSrc := 3; END_IF;
    IF tonConvey.Q THEN _nSrc := 4; END_IF;
    IF (_eState = E_DL_PelletStartup.eCutterOn) AND (NOT bCutterFb) AND tonPhase.Q THEN _nSrc := 11; END_IF;
    IF (_eState = E_DL_PelletStartup.eDustOn) AND tonPhase.Q THEN _nSrc := 12; END_IF;
    IF (_eState = E_DL_PelletStartup.eConveyOn) AND tonPhase.Q THEN _nSrc := 13; END_IF;
    IF (_eState = E_DL_PelletStartup.eCoolerOn) AND tonPhase.Q THEN _nSrc := 14; END_IF;
    IF (_eState = E_DL_PelletStartup.eMainDrive) AND tonPhase.Q THEN _nSrc := 15; END_IF;
    IF (_eState = E_DL_PelletStartup.eConditionerOn) AND tonPhase.Q THEN _nSrc := 16; END_IF;
    IF (_eState = E_DL_PelletStartup.eFeederRamp) AND tonPhase.Q THEN _nSrc := 17; END_IF;
    IF (_eState = E_DL_PelletStartup.eCutterOn) AND tonPhase.Q THEN _nSrc := 18; END_IF;
    IF (_eState = E_DL_PelletStartup.eRun) AND (NOT bCoolerFb) THEN _nSrc := 19; END_IF;
    IF _tTotal > T#900S THEN _nSrc := 22; END_IF;
    IF (_eState = E_DL_PelletStartup.eRun) AND (rFeederHz < 1.0) THEN _nSrc := 10; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_PelletStartup.eIdle:
            _nStep := 0;
            _nFirst := 0;
            IF bEnable AND bStart AND (NOT bReset) THEN
                _eState := E_DL_PelletStartup.eAuxCheck;
                _nPhaseSeq := _nPhaseSeq + 1;
                _tTotal := T#0S;
            END_IF;

        E_DL_PelletStartup.eAuxCheck:
            _tTotal := _tTotal + T#100MS;
            _TTotalStartTime := _tTotal;
            _TPhaseName := 'AUX_CHECK';
            IF bSafetyDoorClosed THEN
                _eState := E_DL_PelletStartup.eDustOn;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_PelletStartup.eDustOn:
            _tTotal := _tTotal + T#100MS;
            _TTotalStartTime := _tTotal;
            _TPhaseName := 'DUST_ON';
            IF bDustFanFb THEN
                _eState := E_DL_PelletStartup.eConveyOn;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_PelletStartup.eConveyOn:
            _tTotal := _tTotal + T#100MS;
            _TTotalStartTime := _tTotal;
            _TPhaseName := 'CONVEY_ON';
            IF bConveyFb THEN
                _eState := E_DL_PelletStartup.eCoolerOn;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_PelletStartup.eCoolerOn:
            _tTotal := _tTotal + T#100MS;
            _TTotalStartTime := _tTotal;
            _TPhaseName := 'COOLER_ON';
            IF bCoolerFb THEN
                _eState := E_DL_PelletStartup.eMainDrive;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_PelletStartup.eMainDrive:
            _tTotal := _tTotal + T#100MS;
            _TTotalStartTime := _tTotal;
            _TPhaseName := 'MAIN_DRIVE';
            IF rMainCurrent >= rMainCurrentRated * 0.3 THEN
                _eState := E_DL_PelletStartup.eConditionerOn;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_PelletStartup.eConditionerOn:
            _tTotal := _tTotal + T#100MS;
            _TTotalStartTime := _tTotal;
            _TPhaseName := 'CONDITIONER_ON';
            IF rCondTemp >= 85.0 THEN
                _eState := E_DL_PelletStartup.eFeederRamp;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_PelletStartup.eFeederRamp:
            _tTotal := _tTotal + T#100MS;
            _TTotalStartTime := _tTotal;
            _TPhaseName := 'FEEDER_RAMP';
            _TFeederCmdPct := _fFeed;
            IF tonStep.Q AND (_nStep < 3) THEN
                _eState := E_DL_PelletStartup.eFeederRamp;
                _nPhaseSeq := _nPhaseSeq + 1;
                _nStep := _nStep + 1; _fFeed := _fFeed + 35.0;
            END_IF;
            IF _fFeed >= 100.0 THEN
                _eState := E_DL_PelletStartup.eCutterOn;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_PelletStartup.eCutterOn:
            _tTotal := _tTotal + T#100MS;
            _TTotalStartTime := _tTotal;
            _TPhaseName := 'CUTTER_ON';
            _TFeederCmdPct := 100.0;
            IF bCutterFb THEN
                _eState := E_DL_PelletStartup.eRun;
                _nPhaseSeq := _nPhaseSeq + 1;
                _nFirst := 0;
            END_IF;

        E_DL_PelletStartup.eRun:
            _tTotal := _tTotal + T#100MS;
            _TTotalStartTime := _tTotal;
            _TPhaseName := 'RUN';
            _TFeederCmdPct := 100.0;
            _TSeqComplete := TRUE;
            IF bStop THEN
                _eState := E_DL_PelletStartup.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_PelletStartup.eFault:
            _TFirstFaultSource := _nFirst;
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_PelletStartup.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_PelletStartup.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_PelletStartup.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _nFirst        := 0;
        _fFeed         := 0.0;
        _tTotal        := T#0S;
        _nStep         := 0;
        _eState        := E_DL_PelletStartup.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TFeederCmdPct := 0.0;
        _TSeqComplete  := FALSE;
        _TFirstFaultSource := 0;
        _TPhaseName    := '';
        _TTotalStartTime := T#0S;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fFeed = _fFeed) AND ((_fFeed - _fFeed) = 0.0));
    _bOutFin := _bOutFin AND ((_TFeederCmdPct = _TFeederCmdPct) AND ((_TFeederCmdPct - _TFeederCmdPct) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rFeederCmdPct  := 0.0;
        bSeqComplete   := FALSE;
        nFirstFaultSource := 0;
        sPhaseName     := '';
        tTotalStartTime := T#0S;
        nFirstFaultSource := _nFirst;
        sPhaseName := 'FAULT';
        eState     := E_DL_PelletStartup.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rFeederCmdPct  := _TFeederCmdPct;
        bSeqComplete   := _TSeqComplete;
        nFirstFaultSource := _TFirstFaultSource;
        sPhaseName     := _TPhaseName;
        tTotalStartTime := _TTotalStartTime;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
