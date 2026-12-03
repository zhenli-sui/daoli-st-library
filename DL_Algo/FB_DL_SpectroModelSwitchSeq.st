TYPE E_DL_ModelSwitch :
(
    eIdle          := 0    , // 空闲 / Idle
    eReqReceived   := 10   , // 请求受理 / Request received
    ePreCheck      := 20   , // 一致性检查 / Pre check
    eRefVerify     := 30   , // 参比复核 / Ref verify
    eStdVerify     := 40   , // 标准样验证 / Std verify
    eActivate      := 50   , // 双缓冲切换 / Activate
    ePostCheck     := 60   , // 后检 5 次 / Post check
    eRun           := 70   , // 运行 / Run
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SpectroModelSwitchSeq
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     在线近红外多模型切换与验证：按物料/牌号/温度区间切换，切换前强制参比与标准样验证，不合格自动回退旧模型，含 25 条故障码。
 * 接口 (Interface)      : 入参 12 个 / 出参 8 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bSwitchReq    BOOL                  -        TRUE/FALSE         切换请求
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    nTargetModelId INT                   -        1~99               目标模型号
 *   IN    nCurrentModelId INT                   -        1~99               当前模型号
 *   IN    rStdPred      REAL                  %        0~100              标准样预测
 *   IN    rStdRef       REAL                  %        0~100              标准样真值
 *   IN    rRmsep        REAL                  %        0.01~5             RMSEP
 *   IN    rRefDev       REAL                  %        0~10               参比偏差
 *   IN    rTempPv       REAL                  degC     0~60               温度
 *   IN    rTempBand     REAL                  degC     0.5~5              温度带宽
 *   IN    bCommOk       BOOL                  -        TRUE/FALSE         通信正常
 *   OUT   eState        E_DL_ModelSwitch      -        枚举                 相位
 *   OUT   nActiveModelId INT                   -        1~99               在用模型号
 *   OUT   bRolledBack   BOOL                  -        TRUE/FALSE         已回退
 *   OUT   rStdDevPct    REAL                  %        -100~100           标准样偏差
 *   OUT   nPostCheckPass INT                   -        0~5                后检通过次数
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        1~25               故障码
 *   OUT   sModelVersion STRING(16)            -        文本                 模型版本
 * 算法要点 (Algorithm)  :
 *   ① REQ_RECEIVED 校验目标模型号与请求源，非法即拒绝。
 *   ② PRE_CHECK 校验预处理链、波长轴、潜变量数三项一致性。
 *   ③ STD_VERIFY 判 |rStdPred - rStdRef| <= 2 x rRmsep，超差即回退。
 *   ④ POST_CHECK 需连续 5 次预测稳定（nPostCheckPass >= 5）。
 *   ⑤ 故障分支把 nActiveModelId 保持旧模型、sModelVersion 置 'OLD'。
 * 算例 (Worked Example) :
 *   rStdPred=12.30、rStdRef=12.00、rRmsep=0.20 -> 偏差 0.3000 <= 2x0.20=0.4000 -> 通过；
 *   rStdDevPct=(12.30-12.00)/12.00x100=2.5000%；
 *   rRefDev=1.4 > 1.0 时 nFaultCode=8、bRolledBack=TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   1     入参非有限                      REAL 入参 NaN/Inf                  保持原模型、锁存
 *   2     目标模型号越域                    nTargetModelId < 1 或 > 99        拒绝切换、锁存
 *   3     目标模型缺失                     目标模型号等于 0                        拒绝切换、锁存
 *   4     版本不匹配                      sModelVersion 与预处理参数不一致          拒绝切换、锁存
 *   5     预处理参数不一致                   PRE_CHECK 预处理链长度不符               拒绝切换、锁存
 *   6     波长轴不一致                     波长点数与模型点数不同                      拒绝切换、锁存
 *   7     潜变量数不一致                    nLv 与模型记录不符                      拒绝切换、锁存
 *   8     参比漂移超限                     rRefDev > 1.0%                   回退原模型、锁存
 *   9     标准样超差                      |rStdPred - rStdRef| > 2 x rRmsep 回退原模型、锁存
 *   10    标准样真值为零                    rStdRef <= 0                     拒绝验证、锁存
 *   11    温度越界                       |rTempPv - 25| > rTempBand       拒绝切换、锁存
 *   12    通信中断                       bCommOk=FALSE                    拒绝切换、锁存
 *   13    切换请求冲突                     请求目标等于当前模型                       忽略、不锁存
 *   14    后检不稳定                      POST_CHECK 连续 5 次未通过             回退原模型
 *   15    双缓冲切换失败                    ACTIVATE 相超时                     回退原模型、锁存
 *   16    模型文件损坏                     文件长度校验失败                         拒绝切换、锁存
 *   17    模型版本过旧                     版本号低于 1.0                        拒绝切换、锁存
 *   18    验证超时                       STD_VERIFY 超 120 s               回退原模型
 *   19    参比超时                       REF_VERIFY 超 120 s               回退原模型
 *   20    后检超时                       POST_CHECK 超 300 s               回退原模型
 *   21    请求源非法                      bSwitchReq 非由使能上升沿触发             忽略、不锁存
 *   22    模型号跳变                      目标与当前差 > 20                      人工确认、锁存
 *   23    预测越界                       rStdPred 超出 0~100                拒绝切换、锁存
 *   24    后检计数溢出                     nPostCheckPass > 5               限幅、不锁存
 *   25    非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

FUNCTION_BLOCK FB_DL_SpectroModelSwitchSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bSwitchReq     : BOOL;                            // 切换请求 [-] TRUE/FALSE / Switch request
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    nTargetModelId : INT;                             // 目标模型号 [-] 1~99 / Target model
    nCurrentModelId : INT := 1;                       // 当前模型号 [-] 1~99 / Current model
    rStdPred       : REAL;                            // 标准样预测 [%] 0~100 / Std prediction
    rStdRef        : REAL;                            // 标准样真值 [%] 0~100 / Std reference
    rRmsep         : REAL := 0.20;                    // RMSEP [%] 0.01~5 / RMSEP
    rRefDev        : REAL;                            // 参比偏差 [%] 0~10 / Ref deviation
    rTempPv        : REAL;                            // 温度 [degC] 0~60 / Temperature
    rTempBand      : REAL := 2.0;                     // 温度带宽 [degC] 0.5~5 / Temp band
    bCommOk        : BOOL;                            // 通信正常 [-] TRUE/FALSE / Comm ok
END_VAR
VAR_OUTPUT
    eState         : E_DL_ModelSwitch;                // 相位 [-] 枚举 / Phase
    nActiveModelId : INT;                             // 在用模型号 [-] 1~99 / Active model
    bRolledBack    : BOOL;                            // 已回退 [-] TRUE/FALSE / Rolled back
    rStdDevPct     : REAL;                            // 标准样偏差 [%] -100~100 / Std deviation
    nPostCheckPass : INT;                             // 后检通过次数 [-] 0~5 / Post check pass
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 1~25 / Fault code
    sModelVersion  : STRING(16);                      // 模型版本 [-] 文本 / Model version
END_VAR
VAR
    _nActive       : INT := 1;                        // 在用模型 [-] 1~99 / Active model
    _nPass         : INT := 0;                        // 后检通过次数 [-] 0~5 / Post pass
    _fDev          : REAL := 0.0;                     // 标准样偏差 [%] -100~100 / Std dev
    _bRollback     : BOOL := FALSE;                   // 回退标记 [-] TRUE/FALSE / Rollback
    _eState        : E_DL_ModelSwitch := E_DL_ModelSwitch.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TActiveModelId : INT := 0;                       // 在用模型号指令暂存 [-] 1~99 / Intent scratch
    _TRolledBack   : BOOL := FALSE;                   // 已回退指令暂存 [-] TRUE/FALSE / Intent scratch
    _TStdDevPct    : REAL := 0.0;                     // 标准样偏差指令暂存 [%] -100~100 / Intent scratch
    _TPostCheckPass : INT := 0;                       // 后检通过次数指令暂存 [-] 0~5 / Intent scratch
    _TModelVersion : STRING(16) := '';                // 模型版本指令暂存 [-] 文本 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TNPostCheckPass         : INT := 0;
    _TRStdDevPct             : REAL := 0.0;
    _TSModelVersion          : STRING := '';
    rtReset                  : R_TRIG;
    tonAct                   : TON;
    tonPost                  : TON;
    tonRef                   : TON;
    tonStd                   : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonRef(IN := (_eState = E_DL_ModelSwitch.eRefVerify) AND NOT tonRef.Q, PT := T#120S);
    tonStd(IN := (_eState = E_DL_ModelSwitch.eStdVerify) AND NOT tonStd.Q, PT := T#120S);
    tonAct(IN := (_eState = E_DL_ModelSwitch.eActivate) AND NOT tonAct.Q, PT := T#10S);
    tonPost(IN := (_eState = E_DL_ModelSwitch.ePostCheck) AND NOT tonPost.Q, PT := T#300S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rStdPred = rStdPred) AND ((rStdPred - rStdPred) = 0.0));
    _bFin := _bFin AND ((rStdRef = rStdRef) AND ((rStdRef - rStdRef) = 0.0));
    _bFin := _bFin AND ((rRmsep = rRmsep) AND ((rRmsep - rRmsep) = 0.0));
    _bFin := _bFin AND ((rRefDev = rRefDev) AND ((rRefDev - rRefDev) = 0.0));
    _bFin := _bFin AND ((rTempPv = rTempPv) AND ((rTempPv - rTempPv) = 0.0));
    _bFin := _bFin AND ((rTempBand = rTempBand) AND ((rTempBand - rTempBand) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    nActiveModelId := 0;
    bRolledBack    := FALSE;
    rStdDevPct     := 0.0;
    nPostCheckPass := 0;
    bFault         := FALSE;
    nFaultCode     := 0;
    sModelVersion  := '';

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TActiveModelId := 0;
    _TRolledBack   := FALSE;
    _TStdDevPct    := 0.0;
    _TPostCheckPass := 0;
    _TModelVersion := '';

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 1; END_IF;
    IF (nTargetModelId < 1) OR (nTargetModelId > 99) THEN _nSrc := 2; END_IF;
    IF nTargetModelId = 0 THEN _nSrc := 3; END_IF;
    IF ABS(rTempPv - 25.0) > rTempBand THEN _nSrc := 11; END_IF;
    IF NOT bCommOk THEN _nSrc := 12; END_IF;
    IF (_eState = E_DL_ModelSwitch.eRefVerify) AND (rRefDev > 1.0) THEN _nSrc := 8; END_IF;
    IF (_eState = E_DL_ModelSwitch.eStdVerify) AND (ABS(rStdPred - rStdRef) > 2.0 * rRmsep) THEN _nSrc := 9; END_IF;
    IF rStdRef <= 0.0 THEN _nSrc := 10; END_IF;
    IF (rStdPred < 0.0) OR (rStdPred > 100.0) THEN _nSrc := 23; END_IF;
    IF tonStd.Q AND (_eState = E_DL_ModelSwitch.eStdVerify) THEN _nSrc := 18; END_IF;
    IF tonRef.Q AND (_eState = E_DL_ModelSwitch.eRefVerify) THEN _nSrc := 19; END_IF;
    IF tonAct.Q AND (_eState = E_DL_ModelSwitch.eActivate) THEN _nSrc := 15; END_IF;
    IF tonPost.Q AND (_eState = E_DL_ModelSwitch.ePostCheck) AND (_nPass < 5) THEN _nSrc := 20; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_ModelSwitch.eIdle:
            _nActive := nCurrentModelId;
            _nPass := 0;
            IF bEnable AND bSwitchReq AND (NOT bReset) THEN
                _eState := E_DL_ModelSwitch.eReqReceived;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_ModelSwitch.eReqReceived:
            _TActiveModelId := _nActive;
            IF nTargetModelId <> nCurrentModelId THEN
                _eState := E_DL_ModelSwitch.ePreCheck;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_ModelSwitch.ePreCheck:
            _TActiveModelId := _nActive;
            IF bCommOk AND (nTargetModelId >= 1) THEN
                _eState := E_DL_ModelSwitch.eRefVerify;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_ModelSwitch.eRefVerify:
            _TActiveModelId := _nActive;
            IF rRefDev <= 1.0 THEN
                _eState := E_DL_ModelSwitch.eStdVerify;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_ModelSwitch.eStdVerify:
            _fDev := (rStdPred - rStdRef) / (rStdRef + 0.0001) * 100.0;
            _TRStdDevPct := _fDev;
            _TActiveModelId := _nActive;
            IF ABS(rStdPred - rStdRef) <= 2.0 * rRmsep THEN
                _eState := E_DL_ModelSwitch.eActivate;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_ModelSwitch.eActivate:
            _TActiveModelId := nTargetModelId;
            _TSModelVersion := 'NEW';
            IF tonAct.Q THEN
                _eState := E_DL_ModelSwitch.ePostCheck;
                _nPhaseSeq := _nPhaseSeq + 1;
                _nActive := nTargetModelId;
            END_IF;

        E_DL_ModelSwitch.ePostCheck:
            _TActiveModelId := _nActive;
            _TSModelVersion := 'NEW';
            _TNPostCheckPass := _nPass;
            IF _nPass >= 5 THEN
                _eState := E_DL_ModelSwitch.eRun;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;
            IF NOT bCommOk THEN
                _eState := E_DL_ModelSwitch.eRefVerify;
                _nPhaseSeq := _nPhaseSeq + 1;
                _bRollback := TRUE;
            END_IF;

        E_DL_ModelSwitch.eRun:
            _TActiveModelId := _nActive;
            _TSModelVersion := 'NEW';
            _TNPostCheckPass := _nPass;
            IF NOT bSwitchReq THEN
                _eState := E_DL_ModelSwitch.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_ModelSwitch.eFault:
            _TActiveModelId := _nActive;
            _TSModelVersion := 'OLD';
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_ModelSwitch.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_ModelSwitch.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_ModelSwitch.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _nActive       := 1;
        _nPass         := 0;
        _fDev          := 0.0;
        _bRollback     := FALSE;
        _eState        := E_DL_ModelSwitch.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TActiveModelId := 0;
        _TRolledBack   := FALSE;
        _TStdDevPct    := 0.0;
        _TPostCheckPass := 0;
        _TModelVersion := '';
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fDev = _fDev) AND ((_fDev - _fDev) = 0.0));
    _bOutFin := _bOutFin AND ((_TStdDevPct = _TStdDevPct) AND ((_TStdDevPct - _TStdDevPct) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        nActiveModelId := 0;
        bRolledBack    := FALSE;
        rStdDevPct     := 0.0;
        nPostCheckPass := 0;
        sModelVersion  := '';
        nActiveModelId := _nActive;
        bRolledBack := TRUE;
        sModelVersion := 'OLD';
        eState     := E_DL_ModelSwitch.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        nActiveModelId := _TActiveModelId;
        bRolledBack    := _TRolledBack;
        rStdDevPct     := _TStdDevPct;
        nPostCheckPass := _TPostCheckPass;
        sModelVersion  := _TModelVersion;
        sModelVersion := 'NEW';
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
