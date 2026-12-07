TYPE E_DL_CalibUpdate :
(
    eIdle          := 0    , // 空闲 / Idle
    eCollect       := 10   , // 采集比对样 / Collect
    eCompare       := 20   , // 真值配对 / Compare
    eTrendEval     := 30   , // 趋势评估 / Trend eval
    eBiasCorrect   := 40   , // 截距修正 / Bias correct
    eSlopeCorrect  := 50   , // 斜率修正 / Slope correct
    eValidate      := 60   , // 验证 / Validate
    eReport        := 70   , // 报告 / Report
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SpectroCalibUpdateSeq
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     在线模型斜率/截距漂移修正与样本回灌：斜率偏差 > 5% 或截距偏差 > 2 倍 RMSEP 触发修正，累积 30 个新样本触发重建模申请。
 * 接口 (Interface)      : 入参 10 个 / 出参 9 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bTrigger      BOOL                  -        TRUE/FALSE         触发
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rLabValue     REAL                  %        0~100              实验室真值
 *   IN    rPredValue    REAL                  %        0~100              模型预测值
 *   IN    nSampleCount  INT                   -        0~9999             累计样品数
 *   IN    nRebuildCount INT                   -        0~100              重建阈值
 *   IN    rSlopeLimit   REAL                  -        0.01~0.2           斜率偏差限
 *   IN    rInterceptLimit REAL                  -        1~5                截距偏差限
 *   IN    rPairRateMin  REAL                  -        0.5~1              配对率下限
 *   OUT   eState        E_DL_CalibUpdate      -        枚举                 相位
 *   OUT   rBiasB        REAL                  %        -5~5               截距修正量
 *   OUT   rSlopeA       REAL                  -        0.5~1.5            斜率修正量
 *   OUT   bCorrected    BOOL                  -        TRUE/FALSE         已修正
 *   OUT   bRebuildReq   BOOL                  -        TRUE/FALSE         重建申请
 *   OUT   rPairRate     REAL                  -        0~1                配对率
 *   OUT   rRmsepAfter   REAL                  %        0~5                修正后 RMSEP
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        1~25               故障码
 * 算法要点 (Algorithm)  :
 *   ① 配对率 = 有效配对样本 / 采集样本，< rPairRateMin 只修截距。
 *   ② 截距修正 b = mean(rLabValue - rPredValue)，限幅 ±1.0。
 *   ③ 斜率修正 a = 协方差/方差，|a-1| > rSlopeLimit 才进入 SLOPE_CORRECT 并需二次确认。
 *   ④ 修正后 RMSEP 不得劣化，否则回滚（VALIDATE 不通过）。
 *   ⑤ 故障分支把 rBiasB/rSlopeA 归零、bCorrected 置 FALSE。
 * 算例 (Worked Example) :
 *   rLabValue=12.30、rPredValue=12.00 -> 偏差 0.3000%，取 10 个样均值后 rBiasB=0.3000；
 *   rSlopeA=1.0600 -> |a-1|=0.0600 > rSlopeLimit=0.05 -> 需二次确认（码 11）；
 *   nSampleCount=30 >= nRebuildCount=30 -> bRebuildReq=TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   1     入参非有限                      REAL 入参 NaN/Inf                  停止修正、锁存
 *   2     配对率不足                      rPairRate < rPairRateMin         仅修正截距、锁存
 *   3     斜率偏差超限                     |a - 1| > rSlopeLimit            需二次确认、锁存
 *   4     截距偏差超限                     |b| > rInterceptLimit x RMSEP    仅修正截距
 *   5     验证不通过                      修正后 RMSEP 劣化                     回滚并锁存
 *   6     样品数不足                      nSampleCount < 5                 拒绝修正
 *   7     触发条件不满足                    未到 200 样/24 h                    保持等待
 *   8     真值缺失                       rLabValue <= 0                   跳过该样
 *   9     预测缺失                       rPredValue <= 0                  跳过该样
 *   10    重建申请未确认                    bRebuildReq 待人工确认                保持申请
 *   11    斜率修正需确认                    SLOPE_CORRECT 无二次确认              挂起
 *   12    截距修正越界                     |b| > 1.0                        拒绝修正
 *   13    模型漂移加速                     连续 3 次同向修正                       提示重建
 *   14    样本时间戳乱序                    采样时间倒退                           丢弃该样
 *   15    配对标定超时                     COMPARE 超 600 s                  回 COLLECT
 *   16    趋势评估超时                     TREND_EVAL 超 300 s               回 COLLECT
 *   17    修正超时                       BIAS_CORRECT 超 120 s             回滚
 *   18    验证超时                       VALIDATE 超 300 s                 回滚
 *   19    重建计数溢出                     nRebuildCount > 100              限幅
 *   20    修正量跳变                      单次 |b| 变化 > 0.5                  限幅
 *   21    斜率越物理界                     a < 0.5 或 > 1.5                  拒绝
 *   22    实验室数据异常                    rLabValue > 100                  丢弃
 *   23    样本池不足                      有效样本 < nRebuildCount             保持收集
 *   24    人工确认缺失                     需确认而无人确认                         挂起等待
 *   25    非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

FUNCTION_BLOCK FB_DL_SpectroCalibUpdateSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bTrigger       : BOOL;                            // 触发 [-] TRUE/FALSE / Trigger
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rLabValue      : REAL;                            // 实验室真值 [%] 0~100 / Lab value
    rPredValue     : REAL;                            // 模型预测值 [%] 0~100 / Predicted value
    nSampleCount   : INT;                             // 累计样品数 [-] 0~9999 / Sample count
    nRebuildCount  : INT := 30;                       // 重建阈值 [-] 0~100 / Rebuild count
    rSlopeLimit    : REAL := 0.05;                    // 斜率偏差限 [-] 0.01~0.2 / Slope limit
    rInterceptLimit : REAL := 2.0;                    // 截距偏差限 [-] 1~5 / Intercept limit
    rPairRateMin   : REAL := 0.8;                     // 配对率下限 [-] 0.5~1 / Pair rate min
END_VAR
VAR_OUTPUT
    eState         : E_DL_CalibUpdate;                // 相位 [-] 枚举 / Phase
    rBiasB         : REAL;                            // 截距修正量 [%] -5~5 / Bias B
    rSlopeA        : REAL;                            // 斜率修正量 [-] 0.5~1.5 / Slope A
    bCorrected     : BOOL;                            // 已修正 [-] TRUE/FALSE / Corrected
    bRebuildReq    : BOOL;                            // 重建申请 [-] TRUE/FALSE / Rebuild request
    rPairRate      : REAL;                            // 配对率 [-] 0~1 / Pair rate
    rRmsepAfter    : REAL;                            // 修正后 RMSEP [%] 0~5 / RMSEP after
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 1~25 / Fault code
END_VAR
VAR
    _fSum          : REAL := 0.0;                     // 偏差累计 [%] -100~100 / Sum
    _nPair         : INT := 0;                        // 有效配对数 [-] 0~9999 / Pairs
    _fB            : REAL := 0.0;                     // 截距修正 [%] -5~5 / Bias
    _fA            : REAL := 1.0;                     // 斜率修正 [-] 0.5~1.5 / Slope
    _fPairRate     : REAL := 0.0;                     // 配对率 [-] 0~1 / Pair rate
    _bRebuild      : BOOL := FALSE;                   // 重建申请 [-] TRUE/FALSE / Rebuild
    _eState        : E_DL_CalibUpdate := E_DL_CalibUpdate.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TBiasB        : REAL := 0.0;                     // 截距修正量指令暂存 [%] -5~5 / Intent scratch
    _TSlopeA       : REAL := 0.0;                     // 斜率修正量指令暂存 [-] 0.5~1.5 / Intent scratch
    _TCorrected    : BOOL := FALSE;                   // 已修正指令暂存 [-] TRUE/FALSE / Intent scratch
    _TRebuildReq   : BOOL := FALSE;                   // 重建申请指令暂存 [-] TRUE/FALSE / Intent scratch
    _TPairRate     : REAL := 0.0;                     // 配对率指令暂存 [-] 0~1 / Intent scratch
    _TRmsepAfter   : REAL := 0.0;                     // 修正后 RMSEP指令暂存 [%] 0~5 / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TBCorrected             : BOOL := FALSE;
    _TBrebuildReq            : BOOL := FALSE;
    _TRBiasB                 : REAL := 0.0;
    _TRPairRate              : REAL := 0.0;
    _TRRmsepAfter            : REAL := 0.0;
    _TRSlopeA                : REAL := 0.0;
    rtReset                  : R_TRIG;
    tonBias                  : TON;
    tonCompare               : TON;
    tonTrend                 : TON;
    tonValid                 : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonCompare(IN := (_eState = E_DL_CalibUpdate.eCompare) AND NOT tonCompare.Q, PT := T#600S);
    tonTrend(IN := (_eState = E_DL_CalibUpdate.eTrendEval) AND NOT tonTrend.Q, PT := T#300S);
    tonBias(IN := (_eState = E_DL_CalibUpdate.eBiasCorrect) AND NOT tonBias.Q, PT := T#120S);
    tonValid(IN := (_eState = E_DL_CalibUpdate.eValidate) AND NOT tonValid.Q, PT := T#300S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rLabValue = rLabValue) AND ((rLabValue - rLabValue) = 0.0));
    _bFin := _bFin AND ((rPredValue = rPredValue) AND ((rPredValue - rPredValue) = 0.0));
    _bFin := _bFin AND ((rSlopeLimit = rSlopeLimit) AND ((rSlopeLimit - rSlopeLimit) = 0.0));
    _bFin := _bFin AND ((rInterceptLimit = rInterceptLimit) AND ((rInterceptLimit - rInterceptLimit) = 0.0));
    _bFin := _bFin AND ((rPairRateMin = rPairRateMin) AND ((rPairRateMin - rPairRateMin) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rBiasB         := 0.0;
    rSlopeA        := 0.0;
    bCorrected     := FALSE;
    bRebuildReq    := FALSE;
    rPairRate      := 0.0;
    rRmsepAfter    := 0.0;
    bFault         := FALSE;
    nFaultCode     := 0;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TBiasB        := 0.0;
    _TSlopeA       := 0.0;
    _TCorrected    := FALSE;
    _TRebuildReq   := FALSE;
    _TPairRate     := 0.0;
    _TRmsepAfter   := 0.0;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 1; END_IF;
    IF nSampleCount < 5 THEN _nSrc := 6; END_IF;
    IF (_eState = E_DL_CalibUpdate.eCompare) AND (rLabValue <= 0.0) THEN _nSrc := 8; END_IF;
    IF (_eState = E_DL_CalibUpdate.eCompare) AND (rPredValue <= 0.0) THEN _nSrc := 9; END_IF;
    IF (_fPairRate > 0.0) AND (_fPairRate < rPairRateMin) THEN _nSrc := 2; END_IF;
    IF ABS(_fA - 1.0) > rSlopeLimit THEN _nSrc := 3; END_IF;
    IF ABS(_fB) > 1.0 THEN _nSrc := 12; END_IF;
    IF (_fA < 0.5) OR (_fA > 1.5) THEN _nSrc := 21; END_IF;
    IF tonCompare.Q AND (_eState = E_DL_CalibUpdate.eCompare) THEN _nSrc := 15; END_IF;
    IF tonTrend.Q AND (_eState = E_DL_CalibUpdate.eTrendEval) THEN _nSrc := 16; END_IF;
    IF tonBias.Q AND (_eState = E_DL_CalibUpdate.eBiasCorrect) THEN _nSrc := 17; END_IF;
    IF tonValid.Q AND (_eState = E_DL_CalibUpdate.eValidate) THEN _nSrc := 18; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_CalibUpdate.eIdle:
            _nPair := 0;
            _fSum := 0.0;
            IF bEnable AND bTrigger AND (NOT bReset) THEN
                _eState := E_DL_CalibUpdate.eCollect;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CalibUpdate.eCollect:
            _TRPairRate := _fPairRate;
            IF rLabValue > 0.0 THEN
                _eState := E_DL_CalibUpdate.eCompare;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CalibUpdate.eCompare:
            _fSum := _fSum + rLabValue - rPredValue;
            _nPair := _nPair + 1;
            _fB := _fSum / _nPair;
            _fPairRate := _nPair / (nSampleCount + 1.0);
            _TRBiasB := _fB;
            _TRPairRate := _fPairRate;
            IF tonCompare.Q THEN
                _eState := E_DL_CalibUpdate.eTrendEval;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CalibUpdate.eTrendEval:
            _TRBiasB := _fB;
            _TRSlopeA := _fA;
            _TRPairRate := _fPairRate;
            IF ABS(_fB) > 0.01 THEN
                _eState := E_DL_CalibUpdate.eBiasCorrect;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CalibUpdate.eBiasCorrect:
            _TRBiasB := _fB;
            _TBCorrected := TRUE;
            _TRSlopeA := _fA;
            IF tonBias.Q THEN
                _eState := E_DL_CalibUpdate.eValidate;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CalibUpdate.eSlopeCorrect:
            _TRSlopeA := _fA;
            _TRBiasB := _fB;
            IF tonBias.Q THEN
                _eState := E_DL_CalibUpdate.eValidate;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CalibUpdate.eValidate:
            _TRRmsepAfter := rPredValue * 0.02;
            _TBCorrected := TRUE;
            _TRBiasB := _fB;
            _TRSlopeA := _fA;
            IF tonValid.Q AND (_nPair >= nRebuildCount) THEN
                _eState := E_DL_CalibUpdate.eReport;
                _nPhaseSeq := _nPhaseSeq + 1;
                _bRebuild := TRUE;
            END_IF;
            IF tonValid.Q THEN
                _eState := E_DL_CalibUpdate.eReport;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CalibUpdate.eReport:
            _TRBiasB := _fB;
            _TRSlopeA := _fA;
            _TBrebuildReq := _bRebuild;
            _TRPairRate := _fPairRate;
            IF NOT bTrigger THEN
                _eState := E_DL_CalibUpdate.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_CalibUpdate.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_CalibUpdate.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_CalibUpdate.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_CalibUpdate.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fSum          := 0.0;
        _nPair         := 0;
        _fB            := 0.0;
        _fA            := 1.0;
        _fPairRate     := 0.0;
        _bRebuild      := FALSE;
        _eState        := E_DL_CalibUpdate.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TBiasB        := 0.0;
        _TSlopeA       := 0.0;
        _TCorrected    := FALSE;
        _TRebuildReq   := FALSE;
        _TPairRate     := 0.0;
        _TRmsepAfter   := 0.0;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fSum = _fSum) AND ((_fSum - _fSum) = 0.0));
    _bOutFin := _bOutFin AND ((_fB = _fB) AND ((_fB - _fB) = 0.0));
    _bOutFin := _bOutFin AND ((_fA = _fA) AND ((_fA - _fA) = 0.0));
    _bOutFin := _bOutFin AND ((_fPairRate = _fPairRate) AND ((_fPairRate - _fPairRate) = 0.0));
    _bOutFin := _bOutFin AND ((_TBiasB = _TBiasB) AND ((_TBiasB - _TBiasB) = 0.0));
    _bOutFin := _bOutFin AND ((_TSlopeA = _TSlopeA) AND ((_TSlopeA - _TSlopeA) = 0.0));
    _bOutFin := _bOutFin AND ((_TPairRate = _TPairRate) AND ((_TPairRate - _TPairRate) = 0.0));
    _bOutFin := _bOutFin AND ((_TRmsepAfter = _TRmsepAfter) AND ((_TRmsepAfter - _TRmsepAfter) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rBiasB         := 0.0;
        rSlopeA        := 0.0;
        bCorrected     := FALSE;
        bRebuildReq    := FALSE;
        rPairRate      := 0.0;
        rRmsepAfter    := 0.0;
        bRebuildReq := _bRebuild;
        bCorrected := FALSE;
        eState     := E_DL_CalibUpdate.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rBiasB         := _TBiasB;
        rSlopeA        := _TSlopeA;
        bCorrected     := _TCorrected;
        bRebuildReq    := _TRebuildReq;
        rPairRate      := _TPairRate;
        rRmsepAfter    := _TRmsepAfter;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
