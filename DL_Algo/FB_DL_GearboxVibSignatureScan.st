TYPE E_DL_R97_GbxScanSt :
(
    eR97GbxIdle := 0,   // 未使能 / disabled
    eR97GbxScan := 10,   // 逐级扫描 / stage scanning
    eR97GbxDone := 20,   // 扫描完成 / scan complete
    eR97GbxFault := 90   // 故障锁存相 / fault latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_GearboxVibSignatureScan
VAR_INPUT
    bEnable : BOOL := FALSE;   // 使能 [-] / enable
    bReset : BOOL := FALSE;   // 复位：清扫描结果与相 [-] / reset
    fShaftRpm : REAL := 0.0;   // 输入轴转速 [rpm] / input shaft speed [rpm]
    fTeeth1 : REAL := 0.0;   // 一级齿数 [pcs] / stage 1 tooth count
    fTeeth2 : REAL := 0.0;   // 二级齿数 [pcs] / stage 2 tooth count
    fTeeth3 : REAL := 0.0;   // 三级齿数 [pcs] / stage 3 tooth count
    fTeeth4 : REAL := 0.0;   // 四级齿数 [pcs] / stage 4 tooth count
    fAmp1Um : REAL := 0.0;   // 一级啮合幅值 [µm] / stage 1 mesh amplitude [µm]
    fAmp2Um : REAL := 0.0;   // 二级啮合幅值 [µm] / stage 2 mesh amplitude [µm]
    fAmp3Um : REAL := 0.0;   // 三级啮合幅值 [µm] / stage 3 mesh amplitude [µm]
    fAmp4Um : REAL := 0.0;   // 四级啮合幅值 [µm] / stage 4 mesh amplitude [µm]
    fRatio2 : REAL := 1.0;   // 一级到二级速比 [-] / stage 1 to 2 ratio
    fRatio3 : REAL := 1.0;   // 二级到三级速比 [-] / stage 2 to 3 ratio
    fRatio4 : REAL := 1.0;   // 三级到四级速比 [-] / stage 3 to 4 ratio
END_VAR
VAR_OUTPUT
    fDomGmfHz : REAL;   // 主导级啮合频率 [Hz] / dominant mesh frequency [Hz]
    nDomStage : INT;   // 主导级序号 1..4 / dominant stage index
    fDomAmpUm : REAL;   // 主导级幅值 [µm] / dominant amplitude [µm]
    uCause : UINT;   // 成因码 / cause code
    xValid : BOOL;   // 输出有效性 / output validity
END_VAR
VAR CONSTANT
    cStages : INT := 4;   // 固定级数 / fixed stage count
    cRpmPerHz : REAL := 60.0;   // 1 r/s = 60 r/min / rpm per Hz
    cNone : UINT := 0;   // 无成因 / no cause
    cNonFin : UINT := 1;   // 非有限值 / non-finite value
    cDom : UINT := 2;   // 组态越域 / domain violation
    cRatioMin : REAL := 0.05;   // 速比下限 / ratio floor
    cRatioMax : REAL := 50.0;   // 速比上限 / ratio ceiling
END_VAR
VAR
    _eState : E_DL_R97_GbxScanSt := eR97GbxIdle;   // 当前相 [-]/ current state
    _bFault : BOOL := FALSE;   // 故障锁存位 [-]/ fault latch
    _fShaftHz : REAL := 0.0;   // 输入轴转频 [Hz]/ input shaft frequency
    _nDomStage : INT := 0;   // 主导级序号 [-]/ dominant stage index
    _fDomAmp : REAL := 0.0;   // 主导级幅值 [µm]/ dominant amplitude
    _fDomGmf : REAL := 0.0;   // 主导级啮合频率 [Hz]/ dominant mesh frequency
    afTeeth : ARRAY[0..3] OF REAL;   // 各级齿数副本 [-]/ per-stage tooth counts
    afAmp : ARRAY[0..3] OF REAL;   // 各级幅值副本 [µm]/ per-stage amplitudes
    afRatio : ARRAY[0..3] OF REAL;   // 各级累计速比 [-]（M-1 修正）/ cumulative ratio per stage
    i : INT := 0;   // 升序循环游标 [-]/ ascending loop cursor
    _bGmfOk : BOOL := FALSE;   // 委托内核有效性回执 / delegate kernel validity receipt
    _uGmfErr : UINT := 0;   // 委托内核成因回执 / delegate kernel cause receipt
    _fGmfStage : REAL := 0.0;   // 本级啮合频率暂存 [Hz]/ per-stage mesh frequency staging
    _fGmfShaftHz : REAL := 0.0;   // 委托回执落地槽：该级轴转频「只写不读」（RuSTy 全量形参回执要求）/ delegate receipt sink, write-only
    _fGmfSideLo : REAL := 0.0;   // 委托回执落地槽：下边带「只写不读」/ delegate receipt sink, write-only
    _fGmfSideHi : REAL := 0.0;   // 委托回执落地槽：上边带「只写不读」/ delegate receipt sink, write-only
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

METHOD PUBLIC ResetDiag : BOOL
VAR_INPUT
    bForce : BOOL;                           // 强制清诊断标志 / force-clear diagnostic flag
END_VAR
    _nDomStage := 0;                         // 主导级序号归零 / dominant stage index zeroed
    _fDomAmp   := 0.0;                       // 主导幅值归安全侧 / dominant amplitude to safe side
    _fDomGmf   := 0.0;                       // 主导频率归安全侧 / dominant frequency to safe side
    ResetDiag  := bForce;                    // 返回是否已执行 / returns whether executed
END_METHOD

// ---------- 段1 出口安全预置「R21 / R22」 ----------
    fDomGmfHz := 0.0;                                 // 实值出口安全预置 / real output safe preset
    nDomStage := 0;                                     // 计数出口清零 / counter output zeroed
    fDomAmpUm := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE
uCause := cNone;                             // 成因预置：无故障 / cause preset none

// ---------- 段2 定时器与沿检测无条件周期刷新「R7 / R18：IN 与许可做与运算」 ----------
// 本件不含 TON 或 R_TRIG 实例，段2 依设计空置 / no timer instance in this POU, section 2 intentionally empty

// ---------- 段3 入参并集非有限双判「R19」 ----------
xFinAll := (fShaftRpm = fShaftRpm) AND ((fShaftRpm - fShaftRpm) = 0.0) AND (fTeeth1 = fTeeth1) AND ((fTeeth1 - fTeeth1) = 0.0) AND (fTeeth2 = fTeeth2) AND ((fTeeth2 - fTeeth2) = 0.0) AND (fTeeth3 = fTeeth3) AND ((fTeeth3 - fTeeth3) = 0.0) AND (fTeeth4 = fTeeth4) AND ((fTeeth4 - fTeeth4) = 0.0) AND (fAmp1Um = fAmp1Um) AND ((fAmp1Um - fAmp1Um) = 0.0) AND (fAmp2Um = fAmp2Um) AND ((fAmp2Um - fAmp2Um) = 0.0) AND (fAmp3Um = fAmp3Um) AND ((fAmp3Um - fAmp3Um) = 0.0) AND (fAmp4Um = fAmp4Um) AND ((fAmp4Um - fAmp4Um) = 0.0) AND (fRatio2 = fRatio2) AND ((fRatio2 - fRatio2) = 0.0) AND (fRatio3 = fRatio3) AND ((fRatio3 - fRatio3) = 0.0) AND (fRatio4 = fRatio4) AND ((fRatio4 - fRatio4) = 0.0);
IF NOT xFinAll THEN
    _bFault := TRUE;                         // 非有限即锁存 / latch on non-finite input
    _eState := eR97GbxFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
    fDomGmfHz := 0.0;   // 故障侧实值出口 / fault-side real output
    nDomStage := 0;   // 故障侧计数出口 / fault-side counter output
    fDomAmpUm := 0.0;   // 故障侧实值出口 / fault-side real output
    xValid  := FALSE;                        // 有效性置 FALSE / validity FALSE
ELSE
    // ---------- 段4 复位优先：锁存量、相计数与定时器许可一并清零「R20」 ----------
    IF bReset THEN
        _eState := eR97GbxIdle;   // 复位归安全侧 / reset to safe side
        _bFault := FALSE;   // 复位归安全侧 / reset to safe side
        _fShaftHz := 0.0;   // 复位归安全侧 / reset to safe side
        _nDomStage := 0;   // 复位归安全侧 / reset to safe side
        _fDomAmp := 0.0;   // 复位归安全侧 / reset to safe side
        _fDomGmf := 0.0;   // 复位归安全侧 / reset to safe side
    ELSE
        // ---------- 段5 状态机「R6：ENUM + CASE + ELSE 兜底」 ----------
CASE _eState OF
    eR97GbxIdle:
        IF bEnable THEN
            _eState := eR97GbxScan;              // 使能迁入扫描相 / enable enters scan
        END_IF
    eR97GbxScan:
        _fShaftHz := fShaftRpm / cRpmPerHz;      // 输入轴转频 [Hz] / shaft frequency
        afTeeth[0] := fTeeth1;                  // 一级齿数 / stage 1 teeth
        afTeeth[1] := fTeeth2;                  // 二级齿数 / stage 2 teeth
        afTeeth[2] := fTeeth3;                  // 三级齿数 / stage 3 teeth
        afTeeth[3] := fTeeth4;                  // 四级齿数 / stage 4 teeth
        afAmp[0] := fAmp1Um;                    // 一级幅值 / stage 1 amplitude
        afAmp[1] := fAmp2Um;                    // 二级幅值 / stage 2 amplitude
        afAmp[2] := fAmp3Um;                    // 三级幅值 / stage 3 amplitude
        afAmp[3] := fAmp4Um;                    // 四级幅值 / stage 4 amplitude
        afRatio[0] := 1.0;                       // 一级累计速比 = 1 / stage 1 cumulative ratio
        afRatio[1] := fRatio2;                   // 二级累计速比 / stage 2 cumulative ratio
        afRatio[2] := fRatio2 * fRatio3;         // 三级累计速比 / stage 3 cumulative ratio
        afRatio[3] := fRatio2 * fRatio3 * fRatio4;   // 四级累计速比 / stage 4 cumulative ratio
        _nDomStage := 1;                         // 主导级初值取第一级 / start with stage 1
        _fDomAmp   := afAmp[0];                 // 主导幅值初值 / initial dominant amplitude
        IF (fTeeth1 < 1.0) OR (fTeeth2 < 1.0) OR (fTeeth3 < 1.0) OR (fTeeth4 < 1.0)
           OR (fRatio2 < cRatioMin) OR (fRatio2 > cRatioMax)
           OR (fRatio3 < cRatioMin) OR (fRatio3 > cRatioMax)
           OR (fRatio4 < cRatioMin) OR (fRatio4 > cRatioMax) THEN
            _bFault := TRUE;                     // 齿数或速比越域即锁存 / illegal teeth or ratio latched
            uCause  := cDom;                     // 成因落码：组态越域 / cause domain violation
            _eState := eR97GbxFault;             // 迁入故障相 / enter fault
        ELSE
            // M-2 委托：逐级啮合频率一律调属主内核 FC_DL_GearMeshFreqCalc（R140），
            // 该级轴转速 = 输入轴转速 ÷ 该级累计速比；内核自带转速/齿数域闸与出口复检，回执无效即锁存 cDom。
            _fDomGmf := 0.0;
            FC_DL_GearMeshFreqCalc(fShaftRpm := fShaftRpm / afRatio[0], fTeeth := afTeeth[0],
                                   fGmfHz => _fDomGmf, fShaftHz => _fGmfShaftHz,
                                   fSideLoHz => _fGmfSideLo, fSideHiHz => _fGmfSideHi,
                                   xValid => _bGmfOk, uCause => _uGmfErr);   // 一级啮合频率（主导级初值，全量形参回执 E032 合规）/ stage 1 mesh frequency
            IF NOT _bGmfOk THEN
                _bFault := TRUE;                 // 内核回执无效即锁存 / delegate receipt invalid latches fault
                uCause  := cDom;                 // 成因落码：该级组态越属主域 / cause per-stage config out of owner domain
                _eState := eR97GbxFault;         // 迁入故障相 / enter fault
            ELSE
                FOR i := 1 TO cStages - 1 DO      // 二级起逐级比对（M-12：直接用游标 i，删 nIdx 残迹）/ stages 2..4 compared
                    _fGmfStage := 0.0;
                    FC_DL_GearMeshFreqCalc(fShaftRpm := fShaftRpm / afRatio[i], fTeeth := afTeeth[i],
                                           fGmfHz => _fGmfStage, fShaftHz => _fGmfShaftHz,
                                           fSideLoHz => _fGmfSideLo, fSideHiHz => _fGmfSideHi,
                                           xValid => _bGmfOk, uCause => _uGmfErr);   // 该级啮合频率（全量形参回执 E032 合规）/ per-stage mesh frequency
                    IF NOT _bGmfOk THEN
                        _bFault := TRUE;         // 内核回执无效即锁存 / delegate receipt invalid latches fault
                        uCause  := cDom;         // 成因落码：该级组态越属主域 / cause per-stage config out of owner domain
                        _eState := eR97GbxFault; // 迁入故障相 / enter fault
                        EXIT                     // 故障即出循环 / leave loop on fault
                    ELSIF afAmp[i] > _fDomAmp THEN
                        _fDomAmp   := afAmp[i];                              // 更新最大幅值
                        _nDomStage := i + 1;                                  // 级号从 1 起
                        _fDomGmf   := _fGmfStage;                             // 主导级啮合频率随主导级更新 / dominant mesh frequency follows
                    END_IF
                END_FOR
                IF NOT _bFault THEN
                    _eState := eR97GbxDone;          // 扫描完成 / scan complete
                END_IF
            END_IF
        END_IF
    eR97GbxDone:
        IF NOT bEnable THEN
            _eState := eR97GbxIdle;              // 撤使能回空闲 / disable returns to idle
        END_IF
    eR97GbxFault:
        _bFault := TRUE;                         // 故障相驻留，仅复位沿可解除 / hold until reset edge
    ELSE
        _bFault := TRUE;                         // 非法相兜底 / illegal state fallback
        _eState := eR97GbxFault;                 // 迁入故障相 / enter fault
END_CASE;
    END_IF
END_IF

// ---------- 段6 中间量与出口并集复检「R19 三集合」 ----------
xMidFin := (_fDomGmf = _fDomGmf) AND ((_fDomGmf - _fDomGmf) = 0.0)
            AND (_fDomAmp = _fDomAmp) AND ((_fDomAmp - _fDomAmp) = 0.0);  // 中间量并集 / intermediate set
IF NOT xMidFin THEN
    _bFault := TRUE;                         // 中间量非有限亦锁存 / latch on non-finite intermediate
    _eState := eR97GbxFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
END_IF

// ---------- 段7 出口唯一最终裁决「R22 / R23」 ----------
IF _bFault OR (NOT bEnable) THEN
    fDomGmfHz := 0.0;   // 故障侧实值出口 / fault-side real output
    nDomStage := 0;   // 故障侧计数出口 / fault-side counter output
    fDomAmpUm := 0.0;   // 故障侧实值出口 / fault-side real output
    xValid := FALSE;                         // 故障或未使能：输出安全侧 / fault or disabled: safe side
ELSE
    xValid := TRUE;                          // 正常：出口取内部结果 / normal: map internal results
fDomGmfHz := _fDomGmf;                      // 主导级啮合频率 [Hz] / dominant mesh frequency
nDomStage := _nDomStage;                     // 主导级序号 / dominant stage index
fDomAmpUm := _fDomAmp;                       // 主导级幅值 [µm] / dominant amplitude
uCause    := cNone;                          // 无故障成因 / no fault cause
END_IF
END_FUNCTION_BLOCK
