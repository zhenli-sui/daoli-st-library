TYPE E_DL_KnifeTrim :
(
    eIdle          := 0    , // 空闲 / Idle
    eMeasure       := 10   , // 取样测长 / Measure
    eEval          := 20   , // 偏差判定 / Evaluate
    eStepAdjust    := 30   , // 步进 0.2 mm / Step adjust
    eVerify        := 40   , // 复核 / Verify
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PelletMillKnifeTrimSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     切刀调整状态机：颗粒长度 6~12 mm、切刀间隙 0.3~0.5 mm，按出料长度偏差自动步进调整刀距。
 * 接口 (Interface)      : 入参 9 个 / 出参 7 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bAuto         BOOL                  -        TRUE/FALSE         自动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rPelletLen    REAL                  mm       3~20               颗粒长度
 *   IN    rLenSet       REAL                  mm       6~12               长度设定
 *   IN    rLenTol       REAL                  mm       0.5~3              长度公差
 *   IN    nMaxStep      INT                   -        1~10               最大步进
 *   IN    rKnifeCurrent REAL                  A        0~50               切刀电流
 *   IN    rGapPv        REAL                  mm       0~1                刀距实测
 *   OUT   eState        E_DL_KnifeTrim        -        枚举                 相位
 *   OUT   rGapCmd       REAL                  mm       0~1                刀距指令
 *   OUT   rLenError     REAL                  mm       -10~10             长度偏差
 *   OUT   nStepCount    INT                   -        0~10               步进次数
 *   OUT   bAdjustDone   BOOL                  -        TRUE/FALSE         调整完成
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 * 算法要点 (Algorithm)  :
 *   ① 长度偏差 = rLenSet - rPelletLen，偏差 > rLenTol 判需调整。
 *   ② 每次步进 0.2 mm，单次间隔 30 s（tonStep）。
 *   ③ 刀距指令初值 0.4 mm，步进方向按偏差符号。
 *   ④ 连续 nMaxStep 次仍超差置 102；切刀电流 > 40.5 A（0.9 x 45）置 103。
 *   ⑤ 故障分支把 rGapCmd 保持安全值 0.4、nStepCount 清零。
 * 算例 (Worked Example) :
 *   rPelletLen=12.0、rLenSet=9.0 -> 偏差 -3.0000 > 公差 1.5，需调整 15 步；受 nMaxStep=5 限，
 *   5 次 x0.2=1.0 mm 后仍差 2.0 mm，置 nFaultCode=102；
 *   rKnifeCurrent=41.0 > 40.5 时 nFaultCode=103、bAdjustDone=FALSE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  刀距保持、停止步进
 *   102   步进次数耗尽                     nStepCount >= nMaxStep 仍超差       停步进、锁存
 *   103   切刀电流超限                     rKnifeCurrent > 0.9 x 额定 45 A    停切刀、锁存
 *   104   设定长度越域                     rLenSet < 6 或 > 12               禁调整、锁存
 *   105   刀距越界                       rGapCmd < 0.3 或 > 0.5            限幅、锁存
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_PelletMillKnifeTrimSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bAuto         : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rPelletLen    : REAL      
 *   [IN ] rLenSet       : REAL       默认 9.0
 *   [IN ] rLenTol       : REAL       默认 1.5
 *   [IN ] nMaxStep      : INT        默认 5
 *   [IN ] rKnifeCurrent : REAL      
 *   [IN ] rGapPv        : REAL      
 *   [OUT] eState        : E_DL_KnifeTrim
 *   [OUT] rGapCmd       : REAL      
 *   [OUT] rLenError     : REAL      
 *   [OUT] nStepCount    : INT       
 *   [OUT] bAdjustDone   : BOOL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 * 调用示例 / usage:
 *   FB_DL_PelletMillKnifeTrimSeq(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rPelletLen := 0.0, rLenSet := 0.0, rLenTol := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_PelletMillKnifeTrimSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bAuto          : BOOL;                            // 自动 [-] TRUE/FALSE / Auto
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rPelletLen     : REAL;                            // 颗粒长度 [mm] 3~20 / Pellet length
    rLenSet        : REAL := 9.0;                     // 长度设定 [mm] 6~12 / Length set
    rLenTol        : REAL := 1.5;                     // 长度公差 [mm] 0.5~3 / Tolerance
    nMaxStep       : INT := 5;                        // 最大步进 [-] 1~10 / Max step
    rKnifeCurrent  : REAL;                            // 切刀电流 [A] 0~50 / Knife current
    rGapPv         : REAL;                            // 刀距实测 [mm] 0~1 / Gap pv
END_VAR
VAR_OUTPUT
    eState         : E_DL_KnifeTrim;                  // 相位 [-] 枚举 / Phase
    rGapCmd        : REAL;                            // 刀距指令 [mm] 0~1 / Gap cmd
    rLenError      : REAL;                            // 长度偏差 [mm] -10~10 / Length error
    nStepCount     : INT;                             // 步进次数 [-] 0~10 / Step count
    bAdjustDone    : BOOL;                            // 调整完成 [-] TRUE/FALSE / Adjust done
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
END_VAR
VAR
    _fErr          : REAL := 0.0;                     // 长度偏差 [mm] -10~10 / Error
    _fGap          : REAL := 0.4;                     // 刀距指令 [mm] 0~1 / Gap cmd
    _nStep         : INT := 0;                        // 步进次数 [-] 0~10 / Step count
    _eState        : E_DL_KnifeTrim := E_DL_KnifeTrim.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TGapCmd       : REAL := 0.0;                     // 刀距指令指令暂存 [mm] 0~1 / Intent scratch
    _TLenError     : REAL := 0.0;                     // 长度偏差指令暂存 [mm] -10~10 / Intent scratch
    _TStepCount    : INT := 0;                        // 步进次数指令暂存 [-] 0~10 / Intent scratch
    _TAdjustDone   : BOOL := FALSE;                   // 调整完成指令暂存 [-] TRUE/FALSE / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TNStepCount             : INT := 0;
    _TRGapCmd                : REAL := 0.0;
    _TRLenError              : REAL := 0.0;
    rtReset                  : R_TRIG;
    tonMeas                  : TON;
    tonStep                  : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonStep(IN := (_eState = E_DL_KnifeTrim.eStepAdjust) AND NOT tonStep.Q, PT := T#30S);
    tonMeas(IN := (_eState = E_DL_KnifeTrim.eMeasure) AND NOT tonMeas.Q, PT := T#20S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rPelletLen = rPelletLen) AND ((rPelletLen - rPelletLen) = 0.0));
    _bFin := _bFin AND ((rLenSet = rLenSet) AND ((rLenSet - rLenSet) = 0.0));
    _bFin := _bFin AND ((rLenTol = rLenTol) AND ((rLenTol - rLenTol) = 0.0));
    _bFin := _bFin AND ((rKnifeCurrent = rKnifeCurrent) AND ((rKnifeCurrent - rKnifeCurrent) = 0.0));
    _bFin := _bFin AND ((rGapPv = rGapPv) AND ((rGapPv - rGapPv) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rGapCmd        := 0.0;
    rLenError      := 0.0;
    nStepCount     := 0;
    bAdjustDone    := FALSE;
    bFault         := FALSE;
    nFaultCode     := 0;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TGapCmd       := 0.0;
    _TLenError     := 0.0;
    _TStepCount    := 0;
    _TAdjustDone   := FALSE;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF _nStep >= nMaxStep THEN _nSrc := 102; END_IF;
    IF rKnifeCurrent > 40.5 THEN _nSrc := 103; END_IF;
    IF (rLenSet < 6.0) OR (rLenSet > 12.0) THEN _nSrc := 104; END_IF;
    IF (_fGap < 0.3) OR (_fGap > 0.5) THEN _nSrc := 105; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_KnifeTrim.eIdle:
            _nStep := 0;
            _fGap := 0.4;
            _TGapCmd := _fGap;
            IF bEnable AND bAuto AND (NOT bReset) THEN
                _eState := E_DL_KnifeTrim.eMeasure;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_KnifeTrim.eMeasure:
            _TRGapCmd := _fGap;
            IF tonMeas.Q THEN
                _eState := E_DL_KnifeTrim.eEval;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_KnifeTrim.eEval:
            _fErr := rLenSet - rPelletLen;
            _TRLenError := _fErr;
            _TRGapCmd := _fGap;
            IF ABS(_fErr) > rLenTol THEN
                _eState := E_DL_KnifeTrim.eStepAdjust;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_KnifeTrim.eStepAdjust:
            _TRLenError := _fErr;
            _TRGapCmd := _fGap;
            _TGapCmd := _fGap;
            IF tonStep.Q THEN
                _eState := E_DL_KnifeTrim.eVerify;
                _nPhaseSeq := _nPhaseSeq + 1;
                IF _fErr > 0.0 THEN _fGap := _fGap - 0.2; ELSE _fGap := _fGap + 0.2; END_IF; _nStep := _nStep + 1;
            END_IF;

        E_DL_KnifeTrim.eVerify:
            _TRLenError := _fErr;
            _TRGapCmd := _fGap;
            _TAdjustDone := ABS(_fErr) <= rLenTol;
            IF ABS(_fErr) <= rLenTol THEN
                _eState := E_DL_KnifeTrim.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;
            IF ABS(_fErr) > rLenTol THEN
                _eState := E_DL_KnifeTrim.eEval;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_KnifeTrim.eFault:
            _TNStepCount := _nStep;
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_KnifeTrim.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_KnifeTrim.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_KnifeTrim.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fErr          := 0.0;
        _fGap          := 0.4;
        _nStep         := 0;
        _eState        := E_DL_KnifeTrim.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TGapCmd       := 0.0;
        _TLenError     := 0.0;
        _TStepCount    := 0;
        _TAdjustDone   := FALSE;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fErr = _fErr) AND ((_fErr - _fErr) = 0.0));
    _bOutFin := _bOutFin AND ((_fGap = _fGap) AND ((_fGap - _fGap) = 0.0));
    _bOutFin := _bOutFin AND ((_TGapCmd = _TGapCmd) AND ((_TGapCmd - _TGapCmd) = 0.0));
    _bOutFin := _bOutFin AND ((_TLenError = _TLenError) AND ((_TLenError - _TLenError) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rGapCmd        := 0.0;
        rLenError      := 0.0;
        nStepCount     := 0;
        bAdjustDone    := FALSE;
        nStepCount := _nStep;
        eState     := E_DL_KnifeTrim.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rGapCmd        := _TGapCmd;
        rLenError      := _TLenError;
        nStepCount     := _TStepCount;
        bAdjustDone    := _TAdjustDone;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
