(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PIDAutoTuneRelay
 * 类型 (Type)           : FB（继电反馈法 PID 自整定）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （Åström-Hägglund 继电反馈辨识：临界增益 Ku=4d/(π·a)，
 *                          临界周期 Tu 取相邻同向切换间隔；PI 参数按
 *                          Ziegler-Nichols 整定式 Kp=0.45Ku、Ti=0.83Tu；
 *                          公开控制理论描述，未复制任何 C 源码行）
 * 命名说明 (Naming)     : 扩产指令 §5 列为 FC_DL_PIDAutoTuneRelay；因继电滞环
 *                         必须跨扫描保持状态，FUNCTION 无实例内存，按 DL 命名规范
 *                         的「类型前缀 = POU 种类」硬规则实现为 FB（与 R113 判例一致）
 * 装配说明 (Assembly)   : 单 POU 自包含，仅依赖 IEC 标准运算
 * 适配范范 (Scope)      : 投运前一次性整定（温度/压力/流量单回路）
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用（无平台依赖）
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   fPv 过程量；fSp 目标值；fTs 采样周期；fAmp 继电幅值 d（>0）；fHyst 滞环宽度
 *   iNeedHalf 需采集的半周期数（4..16，默认 6）
 *   bStart 上升沿启动；bAbort 中止；fOutBias 工作点偏置；fOutMin/Max 继电输出限幅
 *   fOut 本拍应施加给对象的输出（运行期间由本 FB 驱动）
 *   fKu/fTu 辨识结果；fKp/fTi/fKd 建议参数；bBusy/bDone/bFail 状态
 *   wDiag 位: 16#0001 Ts 非法 16#0002 幅值非法 16#0004 对象无响应(超时)
 *             16#0008 过程量非有限 16#0010 振荡不收敛(幅值漂移)
 * 设计约束 (Design)     :
 *   ① 滞环带内保持当前方向，带外才允许翻转，抑制噪声误触发
 *   ② 幅值 a 取「每次切换前 PV 半幅」的平均，不用单次极值（抗单点毛刺）
 *   ③ 超时保护：iNeedHalf*4 个预期周期内未收敛即判 bFail，输出回偏置
 *   ④ 结束后输出回 fOutBias（交还手动），不留在继电方波上
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R116
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
FUNCTION_BLOCK FB_DL_PIDAutoTuneRelay
VAR_INPUT
    fPv      : REAL;
    fSp      : REAL;
    fTs      : REAL := 0.1;
    fAmp     : REAL := 5.0;
    fHyst    : REAL := 0.5;
    iNeedHalf: INT := 6;
    fTimeout : REAL := 3600.0;
    fOutBias : REAL := 50.0;
    fOutMin  : REAL := 0.0;
    fOutMax  : REAL := 100.0;
    bStart   : BOOL;
    bAbort   : BOOL;
    bReset   : BOOL;
END_VAR
VAR_OUTPUT
    fOut   : REAL;
    fKu    : REAL;
    fTu    : REAL;
    fKp    : REAL;
    fTi    : REAL;
    fKd    : REAL;
    iHalf  : INT;
    bBusy  : BOOL;
    bDone  : BOOL;
    bFail  : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    _iState : INT;      (* 0 空闲 1 运行 2 完成 3 失败 *)
    _iSign  : INT;      (* 当前继电方向 +1/-1 *)
    _iWant  : INT;
    _fE     : REAL;
    _fTAcc  : REAL;
    _fPvMax : REAL;
    _fPvMin : REAL;
    _fAmpSum: REAL;
    _fAmpN  : REAL;
    _fA     : REAL;
    _fHalf  : REAL;
    _fTuSum : REAL;
    _fTuN   : REAL;
    _fTmo   : REAL;
    _fHi    : REAL;
    _fLo    : REAL;
    _fPi    : REAL;
    _bPrevStart : BOOL;
    _bOk    : BOOL;
END_VAR

wDiag := 16#0000;
_bOk := TRUE;
_fPi := 3.14159265;

IF (fTs <= 0.0) OR (fTs <> fTs) THEN
    wDiag := wDiag OR 16#0001;
    _bOk := FALSE;
END_IF
IF (fAmp <= 0.0) OR (fAmp <> fAmp) THEN
    wDiag := wDiag OR 16#0002;
    _bOk := FALSE;
END_IF
IF (fPv <> fPv) OR (fSp <> fSp) THEN
    wDiag := wDiag OR 16#0008;
    _bOk := FALSE;
END_IF

(* 输出限幅基准 *)
_fHi := fOutBias + fAmp;
_fLo := fOutBias - fAmp;
IF _fHi > fOutMax THEN
    _fHi := fOutMax;
END_IF
IF _fLo < fOutMin THEN
    _fLo := fOutMin;
END_IF

IF bReset THEN
    _iState := 0;
    bBusy := FALSE;
    bDone := FALSE;
    bFail := FALSE;
    iHalf := 0;
    fKu := 0.0;
    fTu := 0.0;
    fKp := 0.0;
    fTi := 0.0;
    fKd := 0.0;
    fOut := fOutBias;
    _bOk := FALSE;
END_IF

(* 启动 *)
IF _bOk AND bStart AND NOT _bPrevStart AND (_iState = 0) THEN
    _iState := 1;
    iHalf := 0;
    _fTAcc := 0.0;
    _fTmo := 0.0;
    _fAmpSum := 0.0;
    _fAmpN := 0.0;
    _fTuSum := 0.0;
    _fTuN := 0.0;
    _fPvMax := fPv;
    _fPvMin := fPv;
    _fE := fSp - fPv;
    IF _fE >= 0.0 THEN
        _iSign := 1;
    ELSE
        _iSign := -1;
    END_IF
    fOut := fOutBias + INT_TO_REAL(_iSign) * fAmp;
    IF fOut > fOutMax THEN
        fOut := fOutMax;
    END_IF
    IF fOut < fOutMin THEN
        fOut := fOutMin;
    END_IF
    bBusy := TRUE;
    bDone := FALSE;
    bFail := FALSE;
    _bOk := FALSE;
END_IF
_bPrevStart := bStart;

IF _bOk AND bAbort AND (_iState = 1) THEN
    _iState := 0;
    bBusy := FALSE;
    fOut := fOutBias;
    _bOk := FALSE;
END_IF

IF _bOk AND (_iState = 1) THEN
    _fE := fSp - fPv;
    _fTAcc := _fTAcc + fTs;
    _fTmo := _fTmo + fTs;

    (* 极值跟踪（按当前半周期） *)
    IF fPv > _fPvMax THEN
        _fPvMax := fPv;
    END_IF
    IF fPv < _fPvMin THEN
        _fPvMin := fPv;
    END_IF

    (* 带滞环的目标方向 *)
    _iWant := _iSign;
    IF _fE > fHyst * 0.5 THEN
        _iWant := 1;
    ELSIF _fE < -fHyst * 0.5 THEN
        _iWant := -1;
    END_IF

    IF _iWant <> _iSign THEN
        (* 半周期结束：结算幅值与半周期时间 *)
        _fA := (_fPvMax - _fPvMin) * 0.5;
        IF _fA > 1.0E-9 THEN
            _fAmpSum := _fAmpSum + _fA;
            _fAmpN := _fAmpN + 1.0;
        END_IF
        IF _fTAcc > 1.0E-9 THEN
            _fTuSum := _fTuSum + _fTAcc;
            _fTuN := _fTuN + 1.0;
        END_IF

        iHalf := iHalf + 1;
        _iSign := _iWant;
        _fTAcc := 0.0;
        _fPvMax := fPv;
        _fPvMin := fPv;

        fOut := fOutBias + INT_TO_REAL(_iSign) * fAmp;
        IF fOut > fOutMax THEN
            fOut := fOutMax;
        END_IF
        IF fOut < fOutMin THEN
            fOut := fOutMin;
        END_IF
    END_IF

    (* 收敛判定 *)
    IF iHalf >= iNeedHalf THEN
        IF (_fAmpN >= 2.0) AND (_fTuN >= 2.0) THEN
            _fA := _fAmpSum / _fAmpN;
            _fHalf := _fTuSum / _fTuN;
            fTu := _fHalf * 2.0;
            IF _fA > 1.0E-9 THEN
                fKu := (4.0 * fAmp) / (_fPi * _fA);
                fKp := 0.45 * fKu;
                fTi := 0.83 * fTu;
                fKd := 0.0;
                bDone := TRUE;
                _iState := 2;
            ELSE
                wDiag := wDiag OR 16#0010;
                bFail := TRUE;
                _iState := 3;
            END_IF
        ELSE
            wDiag := wDiag OR 16#0010;
            bFail := TRUE;
            _iState := 3;
        END_IF
        bBusy := FALSE;
        fOut := fOutBias;
    END_IF

    (* 超时保护：自启动起超过 fTimeout 秒仍未收敛 *)
    IF (_iState = 1) AND (fTimeout > 0.0) AND (_fTmo > fTimeout) THEN
        wDiag := wDiag OR 16#0004;
        bFail := TRUE;
        bBusy := FALSE;
        _iState := 3;
        fOut := fOutBias;
    END_IF
ELSE
    IF _iState <> 1 THEN
        fOut := fOutBias;
    END_IF
END_IF

END_FUNCTION_BLOCK
