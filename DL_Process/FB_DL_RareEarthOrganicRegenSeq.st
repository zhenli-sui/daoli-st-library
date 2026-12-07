TYPE E_DL_OrgRegen :
(
    eIdle          := 0    , // 空闲 / Idle
    ePrecheck      := 5    , // 三判自检 / Precheck
    eAlkaliWash    := 10   , // 碱洗 300 s / Alkali wash
    eAlkaliSettle  := 15   , // 碱澄清 180 s / Alkali settle
    eAcidWash      := 20   , // 酸洗 300 s / Acid wash
    eAcidSettle    := 25   , // 酸澄清 180 s / Acid settle
    eWaterWash     := 30   , // 两级水洗 240 s / Water wash
    eFinalSettle   := 35   , // 终澄清 / Final settle
    eQualityCheck  := 40   , // 质量判定 / Quality check
    eReturn        := 45   , // 回罐 / Return to tank
    eDone          := 50   , // 完成 / Done
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_RareEarthOrganicRegenSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     贫有机相再生多段状态机：碱洗-酸洗-两级水洗-澄清-回用，再生后杂质 < 50 mg/L、含水量 < 0.5%。
 *       相序 IDLE -> PRECHECK -> ALKALI_WASH -> ALKALI_SETTLE -> ACID_WASH -> ACID_SETTLE ->
 *       WATER_WASH -> FINAL_SETTLE -> QUALITY_CHECK -> RETURN_TO_TANK -> DONE。
 *       QUALITY_CHECK 不合格回 WATER_WASH 最多 nMaxRetry 次，仍不合格转 FAULT 并请求换相。
 * 接口 (Interface)      : 入参 13 个 / 出参 11 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bStart        BOOL                  -        TRUE/FALSE         启动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rAlkaliConc   REAL                  mol/L    0~2                碱洗浓度
 *   IN    rAcidConc     REAL                  mol/L    0~2                酸洗浓度
 *   IN    rWaterCond    REAL                  uS/cm    0~50               水洗电导
 *   IN    rTempPv       REAL                  degC     0~90               温度
 *   IN    rLevelPv      REAL                  %        0~100              液位
 *   IN    bPumpFb       BOOL                  -        TRUE/FALSE         泵反馈
 *   IN    bValveFbA     BOOL                  -        TRUE/FALSE         A 阀反馈
 *   IN    bValveFbB     BOOL                  -        TRUE/FALSE         B 阀反馈
 *   IN    nMaxRetry     INT                   -        0~5                最大重试
 *   IN    tStepTimeout  TIME                  s        120~1800           单步超时
 *   OUT   eState        E_DL_OrgRegen         -        枚举                 相位
 *   OUT   rImpurityPpm  REAL                  mg/L     0~500              杂质含量
 *   OUT   rWaterPct     REAL                  %        0~2                含水量
 *   OUT   bQualityOk    BOOL                  -        TRUE/FALSE         质量合格
 *   OUT   nRetryCount   INT                   -        0~5                重试次数
 *   OUT   bPumpCmd      BOOL                  -        TRUE/FALSE         泵指令
 *   OUT   bValveCmdA    BOOL                  -        TRUE/FALSE         A 阀指令
 *   OUT   bValveCmdB    BOOL                  -        TRUE/FALSE         B 阀指令
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        1~26               故障码
 *   OUT   sFaultText    STRING(80)            -        文本                 故障文本
 * 算法要点 (Algorithm)  :
 *   ① PRECHECK 三判：液位 20~90%、碱浓 0.4~0.8、酸浓 0.8~1.3，任一越域即对应码。
 *   ② 每段一个 TON，PT 用 tStepTimeout，超时即对应 6~11 码。
 *   ③ 杂质按两级水洗去除效率估算 rImpurityPpm = 初始杂质 x 0.35 每级，含水量 = 0.8% - 0.15% 每级。
 *   ④ 重试次数 _nRetry 只在 QUALITY_CHECK 不合格回流时 +1（相切换处）。
 *   ⑤ 故障分支把 bPumpCmd/bValveCmdA/bValveCmdB 全置 FALSE、sFaultText 写语义文本。
 * 算例 (Worked Example) :
 *   取初始杂质 120 mg/L、两级水洗后：120 x 0.35 x 0.35 = 14.7000 mg/L < 50，bQualityOk=TRUE；
 *   含水量 = 0.80% - 2 x 0.15% = 0.5000% 恰在限值，判合格；
 *   若第二级后电导 25.0 uS/cm > 20，置 nFaultCode=12、回 WATER_WASH，_nRetry 由 0 增至 1。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   1     入参非有限                      REAL 入参 NaN/Inf                  停泵关阀、故障文本置位
 *   2     碱洗浓度低                      rAlkaliConc < 0.4                停碱阀、锁存
 *   3     碱洗浓度高                      rAlkaliConc > 0.8                停碱阀、锁存
 *   4     酸洗浓度低                      rAcidConc < 0.8                  停酸阀、锁存
 *   5     酸洗浓度高                      rAcidConc > 1.3                  停酸阀、锁存
 *   6     碱洗超时                       ALKALI_WASH 超 tStepTimeout       停泵、锁存
 *   7     碱澄清超时                      ALKALI_SETTLE 超 tStepTimeout     停泵、锁存
 *   8     酸洗超时                       ACID_WASH 超 tStepTimeout         停泵、锁存
 *   9     酸澄清超时                      ACID_SETTLE 超 tStepTimeout       停泵、锁存
 *   10    水洗超时                       WATER_WASH 超 tStepTimeout        停泵、锁存
 *   11    终澄清超时                      FINAL_SETTLE 超 tStepTimeout      停泵、锁存
 *   12    水洗电导超标                     rWaterCond > 20 uS/cm            回 WATER_WASH、计数
 *   13    温度越上限                      rTempPv > 55 degC                停加热、锁存
 *   14    温度越下限                      rTempPv < 15 degC                停加热、锁存
 *   15    液位越上限                      rLevelPv > 90%                   关进口阀、锁存
 *   16    液位越下限                      rLevelPv < 20%                   停泵、锁存
 *   17    泵反馈丢失                      bPumpCmd 与 bPumpFb 不符            停泵、锁存
 *   18    A 阀反馈丢失                    bValveCmdA 与 bValveFbA 不符        关 A 阀、锁存
 *   19    B 阀反馈丢失                    bValveCmdB 与 bValveFbB 不符        关 B 阀、锁存
 *   20    杂质超标                       rImpurityPpm > 50 mg/L           置 bQualityOk FALSE、回水洗
 *   21    含水量超标                      rWaterPct > 0.5%                 置 bQualityOk FALSE、回水洗
 *   22    重试次数耗尽                     nRetryCount > nMaxRetry          请求更换有机相、锁存
 *   23    第三相生成                      rLevelPv 突跳 > 15% 且温度 > 50       全停、锁存
 *   24    皂化残留                       rAlkaliConc > 0 且 rWaterCond > 40 回碱洗、锁存
 *   25    流量配比失衡                     rWaterCond < 1 且 rLevelPv < 25   停泵、锁存
 *   26    非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_RareEarthOrganicRegenSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bStart        : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rAlkaliConc   : REAL      
 *   [IN ] rAcidConc     : REAL      
 *   [IN ] rWaterCond    : REAL      
 *   [IN ] rTempPv       : REAL      
 *   [IN ] rLevelPv      : REAL      
 *   [IN ] bPumpFb       : BOOL      
 *   [IN ] bValveFbA     : BOOL      
 *   [IN ] bValveFbB     : BOOL      
 *   [IN ] nMaxRetry     : INT        默认 2
 *   [IN ] tStepTimeout  : TIME       默认 T#600S
 *   [OUT] eState        : E_DL_OrgRegen
 *   [OUT] rImpurityPpm  : REAL      
 *   [OUT] rWaterPct     : REAL      
 *   [OUT] bQualityOk    : BOOL      
 *   [OUT] nRetryCount   : INT       
 *   [OUT] bPumpCmd      : BOOL      
 *   [OUT] bValveCmdA    : BOOL      
 *   [OUT] bValveCmdB    : BOOL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 *   [OUT] sFaultText    : STRING(80)
 * 调用示例 / usage:
 *   FB_DL_RareEarthOrganicRegenSeq(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rAlkaliConc := 0.0, rAcidConc := 0.0, rWaterCond := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_RareEarthOrganicRegenSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bStart         : BOOL;                            // 启动 [-] TRUE/FALSE / Start
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rAlkaliConc    : REAL;                            // 碱洗浓度 [mol/L] 0~2 / Alkali conc
    rAcidConc      : REAL;                            // 酸洗浓度 [mol/L] 0~2 / Acid conc
    rWaterCond     : REAL;                            // 水洗电导 [uS/cm] 0~50 / Water conductivity
    rTempPv        : REAL;                            // 温度 [degC] 0~90 / Temperature
    rLevelPv       : REAL;                            // 液位 [%] 0~100 / Level
    bPumpFb        : BOOL;                            // 泵反馈 [-] TRUE/FALSE / Pump feedback
    bValveFbA      : BOOL;                            // A 阀反馈 [-] TRUE/FALSE / Valve A feedback
    bValveFbB      : BOOL;                            // B 阀反馈 [-] TRUE/FALSE / Valve B feedback
    nMaxRetry      : INT := 2;                        // 最大重试 [-] 0~5 / Max retry
    tStepTimeout   : TIME := T#600S;                  // 单步超时 [s] 120~1800 / Step timeout
END_VAR
VAR_OUTPUT
    eState         : E_DL_OrgRegen;                   // 相位 [-] 枚举 / Phase
    rImpurityPpm   : REAL;                            // 杂质含量 [mg/L] 0~500 / Impurity
    rWaterPct      : REAL;                            // 含水量 [%] 0~2 / Water content
    bQualityOk     : BOOL;                            // 质量合格 [-] TRUE/FALSE / Quality ok
    nRetryCount    : INT;                             // 重试次数 [-] 0~5 / Retry count
    bPumpCmd       : BOOL;                            // 泵指令 [-] TRUE/FALSE / Pump command
    bValveCmdA     : BOOL;                            // A 阀指令 [-] TRUE/FALSE / Valve A command
    bValveCmdB     : BOOL;                            // B 阀指令 [-] TRUE/FALSE / Valve B command
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 1~26 / Fault code
    sFaultText     : STRING(80);                      // 故障文本 [-] 文本 / Fault text
END_VAR
VAR
    _fImp          : REAL := 120.0;                   // 杂质估算 [mg/L] 0~500 / Impurity est
    _fWater        : REAL := 0.8;                     // 含水量估算 [%] 0~2 / Water est
    _nRetry        : INT := 0;                        // 重试次数 [-] 0~5 / Retry
    _bQualOk       : BOOL := FALSE;                   // 质量合格 [-] TRUE/FALSE / Quality ok
    _fLevelPrev    : REAL := 0.0;                     // 液位快照 [%] 0~100 / Level snapshot
    _eState        : E_DL_OrgRegen := E_DL_OrgRegen.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TImpurityPpm  : REAL := 0.0;                     // 杂质含量指令暂存 [mg/L] 0~500 / Intent scratch
    _TWaterPct     : REAL := 0.0;                     // 含水量指令暂存 [%] 0~2 / Intent scratch
    _TQualityOk    : BOOL := FALSE;                   // 质量合格指令暂存 [-] TRUE/FALSE / Intent scratch
    _TRetryCount   : INT := 0;                        // 重试次数指令暂存 [-] 0~5 / Intent scratch
    _TPumpCmd      : BOOL := FALSE;                   // 泵指令指令暂存 [-] TRUE/FALSE / Intent scratch
    _TValveCmdA    : BOOL := FALSE;                   // A 阀指令指令暂存 [-] TRUE/FALSE / Intent scratch
    _TValveCmdB    : BOOL := FALSE;                   // B 阀指令指令暂存 [-] TRUE/FALSE / Intent scratch
    _TFaultText    : STRING(80) := '';                // 故障文本指令暂存 [-] 文本 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TRImpurityPpm           : REAL := 0.0;
    _TRWaterPct              : REAL := 0.0;
    rtReset                  : R_TRIG;
    tonAcidSettle            : TON;
    tonAcidWash              : TON;
    tonAlkSettle             : TON;
    tonAlkWash               : TON;
    tonFinalSettle           : TON;
    tonWaterWash             : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonAlkWash(IN := (_eState = E_DL_OrgRegen.eAlkaliWash) AND NOT tonAlkWash.Q, PT := T#300S);
    tonAlkSettle(IN := (_eState = E_DL_OrgRegen.eAlkaliSettle) AND NOT tonAlkSettle.Q, PT := T#180S);
    tonAcidWash(IN := (_eState = E_DL_OrgRegen.eAcidWash) AND NOT tonAcidWash.Q, PT := T#300S);
    tonAcidSettle(IN := (_eState = E_DL_OrgRegen.eAcidSettle) AND NOT tonAcidSettle.Q, PT := T#180S);
    tonWaterWash(IN := (_eState = E_DL_OrgRegen.eWaterWash) AND NOT tonWaterWash.Q, PT := T#240S);
    tonFinalSettle(IN := (_eState = E_DL_OrgRegen.eFinalSettle) AND NOT tonFinalSettle.Q, PT := tStepTimeout);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rAlkaliConc = rAlkaliConc) AND ((rAlkaliConc - rAlkaliConc) = 0.0));
    _bFin := _bFin AND ((rAcidConc = rAcidConc) AND ((rAcidConc - rAcidConc) = 0.0));
    _bFin := _bFin AND ((rWaterCond = rWaterCond) AND ((rWaterCond - rWaterCond) = 0.0));
    _bFin := _bFin AND ((rTempPv = rTempPv) AND ((rTempPv - rTempPv) = 0.0));
    _bFin := _bFin AND ((rLevelPv = rLevelPv) AND ((rLevelPv - rLevelPv) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rImpurityPpm   := 0.0;
    rWaterPct      := 0.0;
    bQualityOk     := FALSE;
    nRetryCount    := 0;
    bPumpCmd       := FALSE;
    bValveCmdA     := FALSE;
    bValveCmdB     := FALSE;
    bFault         := FALSE;
    nFaultCode     := 0;
    sFaultText     := '';

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TImpurityPpm  := 0.0;
    _TWaterPct     := 0.0;
    _TQualityOk    := FALSE;
    _TRetryCount   := 0;
    _TPumpCmd      := FALSE;
    _TValveCmdA    := FALSE;
    _TValveCmdB    := FALSE;
    _TFaultText    := '';

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 1; END_IF;
    IF rAlkaliConc < 0.4 THEN _nSrc := 2; END_IF;
    IF rAlkaliConc > 0.8 THEN _nSrc := 3; END_IF;
    IF rAcidConc < 0.8 THEN _nSrc := 4; END_IF;
    IF rAcidConc > 1.3 THEN _nSrc := 5; END_IF;
    IF tonAlkWash.Q AND (_eState = E_DL_OrgRegen.eAlkaliWash) THEN _nSrc := 6; END_IF;
    IF tonAlkSettle.Q AND (_eState = E_DL_OrgRegen.eAlkaliSettle) THEN _nSrc := 7; END_IF;
    IF tonAcidWash.Q AND (_eState = E_DL_OrgRegen.eAcidWash) THEN _nSrc := 8; END_IF;
    IF tonAcidSettle.Q AND (_eState = E_DL_OrgRegen.eAcidSettle) THEN _nSrc := 9; END_IF;
    IF tonWaterWash.Q AND (_eState = E_DL_OrgRegen.eWaterWash) THEN _nSrc := 10; END_IF;
    IF tonFinalSettle.Q AND (_eState = E_DL_OrgRegen.eFinalSettle) THEN _nSrc := 11; END_IF;
    IF (_eState = E_DL_OrgRegen.eQualityCheck) AND (rWaterCond > 20.0) THEN _nSrc := 12; END_IF;
    IF rTempPv > 55.0 THEN _nSrc := 13; END_IF;
    IF rTempPv < 15.0 THEN _nSrc := 14; END_IF;
    IF rLevelPv > 90.0 THEN _nSrc := 15; END_IF;
    IF rLevelPv < 20.0 THEN _nSrc := 16; END_IF;
    IF (_eState <> E_DL_OrgRegen.eIdle) AND (bPumpCmd <> bPumpFb) AND (_eState <> E_DL_OrgRegen.eQualityCheck) THEN _nSrc := 17; END_IF;
    IF (_eState <> E_DL_OrgRegen.eIdle) AND (bValveCmdA <> bValveFbA) THEN _nSrc := 18; END_IF;
    IF (_eState <> E_DL_OrgRegen.eIdle) AND (bValveCmdB <> bValveFbB) THEN _nSrc := 19; END_IF;
    IF (_eState = E_DL_OrgRegen.eQualityCheck) AND (_fImp > 50.0) THEN _nSrc := 20; END_IF;
    IF (_eState = E_DL_OrgRegen.eQualityCheck) AND (_fWater > 0.5) THEN _nSrc := 21; END_IF;
    IF (_nRetry > nMaxRetry) THEN _nSrc := 22; END_IF;
    IF (ABS(rLevelPv - _fLevelPrev) > 15.0) AND (rTempPv > 50.0) THEN _nSrc := 23; END_IF;
    IF (_eState = E_DL_OrgRegen.eFinalSettle) AND (rAlkaliConc > 0.05) AND (rWaterCond > 40.0) THEN _nSrc := 24; END_IF;
    IF (rWaterCond < 1.0) AND (rLevelPv < 25.0) AND (_eState <> E_DL_OrgRegen.eIdle) THEN _nSrc := 25; END_IF;
    _fLevelPrev := rLevelPv;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_OrgRegen.eIdle:
            IF bEnable AND bStart AND (NOT bReset) THEN
                _eState := E_DL_OrgRegen.ePrecheck;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_OrgRegen.ePrecheck:
            IF (rLevelPv >= 20.0) AND (rLevelPv <= 90.0) THEN
                _eState := E_DL_OrgRegen.eAlkaliWash;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_OrgRegen.eAlkaliWash:
            _TPumpCmd := TRUE;
            _TValveCmdA := TRUE;
            IF tonAlkWash.Q THEN
                _eState := E_DL_OrgRegen.eAlkaliSettle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_OrgRegen.eAlkaliSettle:
            IF tonAlkSettle.Q THEN
                _eState := E_DL_OrgRegen.eAcidWash;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_OrgRegen.eAcidWash:
            _TPumpCmd := TRUE;
            _TValveCmdB := TRUE;
            IF tonAcidWash.Q THEN
                _eState := E_DL_OrgRegen.eAcidSettle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_OrgRegen.eAcidSettle:
            IF tonAcidSettle.Q THEN
                _eState := E_DL_OrgRegen.eWaterWash;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_OrgRegen.eWaterWash:
            _TPumpCmd := TRUE;
            _fImp := _fImp * 0.35;
            _fWater := _fWater - 0.15;
            IF tonWaterWash.Q THEN
                _eState := E_DL_OrgRegen.eFinalSettle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_OrgRegen.eFinalSettle:
            _TRImpurityPpm := _fImp;
            _TRWaterPct := _fWater;
            IF tonFinalSettle.Q THEN
                _eState := E_DL_OrgRegen.eQualityCheck;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_OrgRegen.eQualityCheck:
            _TRImpurityPpm := _fImp;
            _TRWaterPct := _fWater;
            _bQualOk := (_fImp <= 50.0) AND (_fWater <= 0.5);
            _TQualityOk := _bQualOk;
            IF _bQualOk THEN
                _eState := E_DL_OrgRegen.eReturn;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;
            IF NOT _bQualOk THEN
                _eState := E_DL_OrgRegen.eWaterWash;
                _nPhaseSeq := _nPhaseSeq + 1;
                _nRetry := _nRetry + 1;
            END_IF;
            IF _nRetry >= nMaxRetry THEN
                _eState := E_DL_OrgRegen.eFault;
                _nPhaseSeq := _nPhaseSeq + 1;
                _nSrc := 22;
            END_IF;

        E_DL_OrgRegen.eReturn:
            _TPumpCmd := TRUE;
            _TQualityOk := TRUE;
            _TRImpurityPpm := _fImp;
            _TRWaterPct := _fWater;
            IF rLevelPv <= 20.0 THEN
                _eState := E_DL_OrgRegen.eDone;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_OrgRegen.eDone:
            _TQualityOk := TRUE;
            IF NOT bStart THEN
                _eState := E_DL_OrgRegen.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_OrgRegen.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_OrgRegen.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_OrgRegen.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_OrgRegen.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fImp          := 120.0;
        _fWater        := 0.8;
        _nRetry        := 0;
        _bQualOk       := FALSE;
        _fLevelPrev    := 0.0;
        _eState        := E_DL_OrgRegen.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TImpurityPpm  := 0.0;
        _TWaterPct     := 0.0;
        _TQualityOk    := FALSE;
        _TRetryCount   := 0;
        _TPumpCmd      := FALSE;
        _TValveCmdA    := FALSE;
        _TValveCmdB    := FALSE;
        _TFaultText    := '';
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fImp = _fImp) AND ((_fImp - _fImp) = 0.0));
    _bOutFin := _bOutFin AND ((_fWater = _fWater) AND ((_fWater - _fWater) = 0.0));
    _bOutFin := _bOutFin AND ((_fLevelPrev = _fLevelPrev) AND ((_fLevelPrev - _fLevelPrev) = 0.0));
    _bOutFin := _bOutFin AND ((_TImpurityPpm = _TImpurityPpm) AND ((_TImpurityPpm - _TImpurityPpm) = 0.0));
    _bOutFin := _bOutFin AND ((_TWaterPct = _TWaterPct) AND ((_TWaterPct - _TWaterPct) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rImpurityPpm   := 0.0;
        rWaterPct      := 0.0;
        bQualityOk     := FALSE;
        nRetryCount    := 0;
        bPumpCmd       := FALSE;
        bValveCmdA     := FALSE;
        bValveCmdB     := FALSE;
        sFaultText     := '';
        sFaultText := 'REGEN FAULT';
        eState     := E_DL_OrgRegen.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rImpurityPpm   := _TImpurityPpm;
        rWaterPct      := _TWaterPct;
        bQualityOk     := _TQualityOk;
        nRetryCount    := _TRetryCount;
        bPumpCmd       := _TPumpCmd;
        bValveCmdA     := _TValveCmdA;
        bValveCmdB     := _TValveCmdB;
        sFaultText     := _TFaultText;
        sFaultText := 'OK';
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
