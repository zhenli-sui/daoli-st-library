(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BiquadIIR
 * 类型 (Type)           : FB（二阶 IIR 双二阶滤波器）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （RBJ Audio EQ Cookbook 二阶节系数式：低通/高通/带通/带阻，
 *                          双线性变换预畸变 w0=2π·f0·Ts；公开规范，未复制 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含（COS/SIN 用 IEC 标准函数）
 * 适配范围 (Scope)      : 需要陡于 6dB/oct 的场合：工频 50Hz 陷波、振动带通、伺服指令整形
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 : 均直接可用；SIN/COS 为 IEC 标准函数
 * 端口语义 (Interface)  :
 *   wMode: 0 低通 1 高通 2 带通 3 带阻(陷波)
 *   fF0 中心/截止频率 Hz；fQ 品质因数（带通/带阻决定带宽，0.05~50）
 *   wDiag 位: 16#0001 入参非有限 16#0002 Ts 非法 16#0004 f0 越 Nyquist
 *             16#0008 Q 非法 16#0010 使能关闭
 * 设计约束 (Design)     :
 *   ① 直接 I 型结构，系数按 a0 归一 ② 参数变化自动重算（w0 预畸变限幅防 cos 抖动）
 *   ③ 首拍重置历史状态，输出 0 起步不跳变
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R115
 * 免责 (Notice)         : MIT/Apache-2.0 发布
 *============================================================================*)
FUNCTION_BLOCK FB_DL_BiquadIIR
VAR_INPUT
    fIn     : REAL;
    fTs     : REAL := 0.001;
    fF0     : REAL := 50.0;      (* Hz *)
    fQ      : REAL := 0.707;     (* 巴特沃斯 Q *)
    wMode   : WORD := 0;
    bEnable : BOOL := TRUE;
    bReset  : BOOL;
END_VAR
VAR_OUTPUT
    fOut    : REAL;
    bValid  : BOOL;
    wDiag   : WORD;
END_VAR
VAR
    _fB0 : REAL;  _fB1 : REAL;  _fB2 : REAL;
    _fA1 : REAL;  _fA2 : REAL;
    _fW0 : REAL;  _fCs : REAL;  _fSn : REAL;  _fAl : REAL;
    _fX1 : REAL;  _fX2 : REAL;  _fY1 : REAL;  _fY2 : REAL;
    _fF0P : REAL; _fQP : REAL;  _fTsP : REAL;  _wModeP : WORD;
    _bInit   : BOOL;
    _bDesign : BOOL;
    _bOk     : BOOL;
END_VAR

IF bReset THEN
    _bInit   := FALSE;
    _bDesign := TRUE;
    _fX1 := 0.0;  _fX2 := 0.0;  _fY1 := 0.0;  _fY2 := 0.0;
    fOut   := 0.0;
    bValid := FALSE;
    wDiag  := 16#0000;
    RETURN;
END_IF;

wDiag := 16#0000;
_bOk := (fIn = fIn) AND ((fIn - fIn) = 0.0)
    AND (fTs = fTs) AND (fF0 = fF0) AND (fQ = fQ);

IF NOT _bOk THEN
    wDiag  := wDiag OR 16#0001;
    bValid := FALSE;
    fOut   := _fY1;
    RETURN;
END_IF;

IF fTs <= 0.0 THEN
    wDiag  := wDiag OR 16#0002;
    bValid := FALSE;
    fOut   := _fY1;
    RETURN;
END_IF;

(* Nyquist 闸：f0 必须低于 0.5/Ts，否则 w0 越过 π *)
IF (fF0 <= 0.0) OR (fF0 >= (0.5 / fTs)) THEN
    wDiag  := wDiag OR 16#0004;
    bValid := FALSE;
    fOut   := _fY1;
    RETURN;
END_IF;

IF (fQ < 0.05) OR (fQ > 50.0) THEN
    wDiag  := wDiag OR 16#0008;
    bValid := FALSE;
    fOut   := _fY1;
    RETURN;
END_IF;

IF NOT bEnable THEN
    wDiag  := wDiag OR 16#0010;
    bValid := FALSE;
    fOut   := _fY1;
    RETURN;
END_IF;

(* ---- 参数变化检测：任一变化即重算系数 ---- *)
IF (fF0 <> _fF0P) OR (fQ <> _fQP) OR (fTs <> _fTsP) OR (wMode <> _wModeP) THEN
    _bDesign := TRUE;
END_IF;

IF _bDesign THEN
    _fF0P  := fF0;
    _fQP   := fQ;
    _fTsP  := fTs;
    _wModeP := wMode;

    _fW0 := 6.283185307179586 * fF0 * fTs;
    IF _fW0 < 1.0E-5 THEN
        _fW0 := 1.0E-5;
    ELSIF _fW0 > 3.0 THEN
        _fW0 := 3.0;
    END_IF;
    _fCs := COS(_fW0);
    _fSn := SIN(_fW0);
    _fAl := _fSn / (2.0 * fQ);

    CASE wMode OF
    0:  (* 低通 Low-pass *)
        _fB0 := (1.0 - _fCs) * 0.5;
        _fB1 := 1.0 - _fCs;
        _fB2 := _fB0;
    1:  (* 高通 High-pass *)
        _fB0 := (1.0 + _fCs) * 0.5;
        _fB1 := -(1.0 + _fCs);
        _fB2 := _fB0;
    2:  (* 带通 Band-pass（0 dB 峰值） *)
        _fB0 := _fAl;
        _fB1 := 0.0;
        _fB2 := -_fAl;
    3:  (* 带阻/陷波 Notch *)
        _fB0 := 1.0;
        _fB1 := -2.0 * _fCs;
        _fB2 := 1.0;
    ELSE
        _fB0 := 1.0;  _fB1 := 0.0;  _fB2 := 0.0;   (* 非法模式退化为直通 *)
    END_CASE;

    (* 以 a0 = 1+alpha 归一；a0 恒 >1 故无除零 *)
    _fB0 := _fB0 / (1.0 + _fAl);
    _fB1 := _fB1 / (1.0 + _fAl);
    _fB2 := _fB2 / (1.0 + _fAl);
    _fA1 := (-2.0 * _fCs) / (1.0 + _fAl);
    _fA2 := (1.0 - _fAl) / (1.0 + _fAl);

    IF NOT _bInit THEN
        _fX1 := 0.0;  _fX2 := 0.0;  _fY1 := 0.0;  _fY2 := 0.0;
        _bInit := TRUE;
    END_IF;
    _bDesign := FALSE;
END_IF;

(* ---- 直接 I 型差分方程 ---- *)
_fY2 := _fY1;
_fY1 := _fB0 * fIn + _fB1 * _fX1 + _fB2 * _fX2 - _fA1 * _fY1 - _fA2 * _fY2;
_fX2 := _fX1;
_fX1 := fIn;

IF _fY1 > 1.0E12 THEN
    _fY1 := 1.0E12;
ELSIF _fY1 < -1.0E12 THEN
    _fY1 := -1.0E12;
END_IF;

fOut   := _fY1;
bValid := TRUE;
END_FUNCTION_BLOCK
