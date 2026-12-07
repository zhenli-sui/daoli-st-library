(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HighPass1st
 * 类型 (Type)           : FB（一阶高通滤波 / 去趋势）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （一阶 RC 高通：y[k]=a·(y[k-1]+x[k]-x[k-1])，a=T/(T+Ts)；
 *                          经典数字滤波教科书标准式，未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含，仅依赖 IEC 标准运算
 * 适配范围 (Scope)      : 剔除测点慢漂移/零点漂移，保留动态分量；振动、压力脉动预处理
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop : 均直接可用（无平台依赖）
 * 端口语义 (Interface)  :
 *   wDiag 位: 16#0001 入参非有限 16#0002 Ts 非法 16#0004 T 非法 16#0008 使能关闭
 * 设计约束 (Design)     :
 *   ① 首拍 fOut := 0（高通无直流分量，直通会把直流当跳变）
 *   ② 状态 _fX1/_fY1 仅在有限入参时更新，坏点不污染
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R115
 * 免责 (Notice)         : MIT/Apache-2.0 发布
 *============================================================================*)
FUNCTION_BLOCK FB_DL_HighPass1st
VAR_INPUT
    fIn     : REAL;              (* 原始采样值 / raw sample *)
    fTs     : REAL := 0.01;      (* 采样周期 s *)
    fT      : REAL := 10.0;      (* 高通时间常数 s（越大越低频被削）*)
    bEnable : BOOL := TRUE;
    bReset  : BOOL;
END_VAR
VAR_OUTPUT
    fOut    : REAL;              (* 高通输出（动态分量）*)
    bValid  : BOOL;
    wDiag   : WORD;
END_VAR
VAR
    _fX1    : REAL;              (* x[k-1] *)
    _fY1    : REAL;              (* y[k-1] *)
    _fA     : REAL;
    _bInit  : BOOL;
    _bOk    : BOOL;
END_VAR

IF bReset THEN
    _bInit := FALSE;
    _fX1   := 0.0;
    _fY1   := 0.0;
    fOut   := 0.0;
    bValid := FALSE;
    wDiag  := 16#0000;
    RETURN;
END_IF;

wDiag := 16#0000;
_bOk := (fIn = fIn) AND ((fIn - fIn) = 0.0) AND (fTs = fTs) AND (fT = fT);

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

IF fT <= 0.0 THEN
    wDiag  := wDiag OR 16#0004;   (* 退化为一阶差分 *)
    bValid := FALSE;
    fOut   := _fY1;
    RETURN;
END_IF;

IF NOT bEnable THEN
    wDiag  := wDiag OR 16#0008;
    bValid := FALSE;
    fOut   := _fY1;
    RETURN;
END_IF;

(* ---- a = T/(T+Ts)，限幅 [0,1] ---- *)
_fA := fT / (fT + fTs);
IF _fA < 0.0 THEN
    _fA := 0.0;
ELSIF _fA > 1.0 THEN
    _fA := 1.0;
END_IF;

IF NOT _bInit THEN
    _fY1   := 0.0;               (* 高通的直流分量不直通 *)
    _fX1   := fIn;
    _bInit := TRUE;
ELSE
    _fY1 := _fA * (_fY1 + fIn - _fX1);   (* RC 高通差分式 *)
    _fX1 := fIn;
END_IF;

IF _fY1 > 1.0E12 THEN
    _fY1 := 1.0E12;
ELSIF _fY1 < -1.0E12 THEN
    _fY1 := -1.0E12;
END_IF;

fOut   := _fY1;
bValid := TRUE;
END_FUNCTION_BLOCK
