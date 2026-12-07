(*==============================================================================
 * 组件名称 (Component)  : FB_DL_LowPass1st
 * 类型 (Type)           : FB（一阶低通滤波）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （一阶 RC 低通后向欧拉离散化：y[k]=y[k-1]+a·(x-y[k-1])，
 *                          a=Ts/(T+Ts)；经典数字滤波教科书标准式，未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含，仅依赖 IEC 标准运算
 * 适配范围 (Scope)      : 测点去噪、给定值平滑、反馈软化；首拍直通防跳变
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用（无平台依赖）
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   fIn/fTs/fT 入参；fOut 滤波值；bValid 本拍是否有效；wDiag 诊断字
 *   wDiag 位: 16#0001 入参非有限(NaN/Inf) 16#0002 Ts 非法 16#0004 T 非法
 *             16#0008 使能关闭（保持输出）
 * 设计约束 (Design)     :
 *   ① 首拍 fOut := fIn（防上电跳变）② a 限幅 [0,1] 保证无条件稳定
 *   ③ 非有限入参不污染状态（保留上一拍 _fY），恢复后自动续算
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R115
 * 免责 (Notice)         : MIT/Apache-2.0 发布
 *============================================================================*)
FUNCTION_BLOCK FB_DL_LowPass1st
VAR_INPUT
    fIn     : REAL;              (* 原始采样值 / raw sample *)
    fTs     : REAL := 0.01;      (* 采样周期 s / sample period *)
    fT      : REAL := 0.1;       (* 时间常数 s / time constant *)
    bEnable : BOOL := TRUE;      (* 使能 / enable *)
    bReset  : BOOL;              (* 复位（清状态，下拍重新直通）/ reset *)
END_VAR
VAR_OUTPUT
    fOut    : REAL;              (* 滤波输出 / filtered output *)
    bValid  : BOOL;              (* 本拍输出有效 / output valid *)
    wDiag   : WORD;              (* 诊断字 / diagnostic word *)
END_VAR
VAR
    _fY     : REAL;              (* 状态：上一拍输出 / state *)
    _fA     : REAL;              (* 平滑系数 / smoothing coefficient *)
    _bInit  : BOOL;              (* 首拍标志 / first-scan flag *)
    _bOk    : BOOL;              (* 入参有限性 / finite check *)
END_VAR

(* ---- 复位段：无条件清状态 ---- *)
IF bReset THEN
    _bInit := FALSE;
    _fY    := 0.0;
    fOut   := 0.0;
    bValid := FALSE;
    wDiag  := 16#0000;
    RETURN;
END_IF;

wDiag := 16#0000;
(* NaN 自反判 + Inf 差值判：单一表达式做有限性闸 / finite gate *)
_bOk := (fIn = fIn) AND ((fIn - fIn) = 0.0) AND (fTs = fTs) AND (fT = fT);

IF NOT _bOk THEN
    wDiag := wDiag OR 16#0001;   (* 非有限入参：保持上一拍，不写状态 *)
    bValid := FALSE;
    fOut   := _fY;
    RETURN;
END_IF;

IF fTs <= 0.0 THEN
    wDiag := wDiag OR 16#0002;   (* 除零闸：Ts 必须为正 *)
    bValid := FALSE;
    fOut   := _fY;
    RETURN;
END_IF;

IF fT <= 0.0 THEN
    wDiag := wDiag OR 16#0004;   (* T 必须为正，否则退化为直通 *)
    bValid := FALSE;
    fOut   := _fY;
    RETURN;
END_IF;

IF NOT bEnable THEN
    wDiag  := wDiag OR 16#0008;
    bValid := FALSE;
    fOut   := _fY;               (* 停用保持，不注入扰动 *)
    RETURN;
END_IF;

(* ---- 系数：a = Ts/(T+Ts)，限幅 [0,1] ---- *)
_fA := fTs / (fT + fTs);
IF _fA < 0.0 THEN
    _fA := 0.0;
ELSIF _fA > 1.0 THEN
    _fA := 1.0;
END_IF;

(* ---- 首拍直通，之后一阶递推 ---- *)
IF NOT _bInit THEN
    _fY    := fIn;
    _bInit := TRUE;
ELSE
    _fY := _fY + _fA * (fIn - _fY);
END_IF;

(* ---- 数值溢出保护（长周期积分漂移）---- *)
IF _fY > 1.0E12 THEN
    _fY := 1.0E12;
ELSIF _fY < -1.0E12 THEN
    _fY := -1.0E12;
END_IF;

fOut   := _fY;
bValid := TRUE;
END_FUNCTION_BLOCK
