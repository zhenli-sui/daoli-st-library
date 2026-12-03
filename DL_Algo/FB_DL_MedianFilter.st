(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MedianFilter
 * 类型 (Type)           : FB（滑动中值滤波）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （滑动窗口中值：环形缓冲 + 窗口副本插入排序取中位，
 *                          经典中值滤波定义，未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含；缓冲定长 15（IEC 静态数组）
 * 适配范围 (Scope)      : 剔除脉冲干扰/毛刺（中值对孤立野值免疫，均值不免疫）
 *                         适合开关量边沿去抖后的模拟量、称重、温度尖峰抑制
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 : 均直接可用（无平台依赖）
 * 端口语义 (Interface)  :
 *   nWin 窗口点数，强制奇数且 3~15（偶数自动 +1，越界钳位）
 *   bFilled 缓冲已装满（未满时以已有点数取中值，输出仍有效）
 *   wDiag 位: 16#0001 入参非有限 16#0002 窗口非法(已钳位) 16#0008 使能关闭
 * 设计约束 (Design)     :
 *   ① 缓冲区满前不做「补零」——否则上电前 nWin-1 拍输出被 0 拉偏
 *   ② 排序只在窗口副本上做，环形缓冲保持时间顺序
 *   ③ 中值取第 (k+1)/2 小（k=当前有效点数）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R115
 * 免责 (Notice)         : MIT/Apache-2.0 发布
 *============================================================================*)
FUNCTION_BLOCK FB_DL_MedianFilter
VAR_INPUT
    fIn     : REAL;
    nWin    : INT := 5;          (* 窗口点数（奇数，3~15）*)
    bEnable : BOOL := TRUE;
    bReset  : BOOL;
END_VAR
VAR_OUTPUT
    fOut    : REAL;
    bValid  : BOOL;
    bFilled : BOOL;              (* 缓冲已满 *)
    wDiag   : WORD;
END_VAR
VAR
    _afBuf  : ARRAY[1..15] OF REAL;   (* 环形缓冲，时间序 *)
    _afTmp  : ARRAY[1..15] OF REAL;   (* 排序副本 *)
    _nWin   : INT;
    _nIdx   : INT;               (* 当前写入位置 1.._nWin *)
    _nCnt   : INT;               (* 已填点数 *)
    _i      : INT;
    _j      : INT;
    _nMed   : INT;
    _fSwap  : REAL;
    _bOk    : BOOL;
END_VAR

IF bReset THEN
    FOR _i := 1 TO 15 DO
        _afBuf[_i] := 0.0;
    END_FOR;
    _nIdx   := 1;
    _nCnt   := 0;
    fOut    := 0.0;
    bValid  := FALSE;
    bFilled := FALSE;
    wDiag   := 16#0000;
    RETURN;
END_IF;

wDiag := 16#0000;

(* ---- 窗口合法性：奇数 + 3~15 ---- *)
_nWin := nWin;
IF _nWin < 3 THEN
    _nWin := 3;
    wDiag := wDiag OR 16#0002;
ELSIF _nWin > 15 THEN
    _nWin := 15;
    wDiag := wDiag OR 16#0002;
END_IF;
IF (_nWin MOD 2) = 0 THEN
    _nWin := _nWin + 1;          (* 偶数窗口无唯一中位，强制升为奇数 *)
    IF _nWin > 15 THEN
        _nWin := 15;
    END_IF;
    wDiag := wDiag OR 16#0002;
END_IF;

_bOk := (fIn = fIn) AND ((fIn - fIn) = 0.0);
IF NOT _bOk THEN
    wDiag  := wDiag OR 16#0001;  (* 坏点不入缓冲：中值滤波的意义正在此 *)
    bValid := (_nCnt > 0);
    fOut   := fOut;
    RETURN;
END_IF;

IF NOT bEnable THEN
    wDiag  := wDiag OR 16#0008;
    bValid := FALSE;
    RETURN;
END_IF;

(* ---- 写入环形缓冲 ---- *)
_afBuf[_nIdx] := fIn;
_nIdx := _nIdx + 1;
IF _nIdx > _nWin THEN
    _nIdx := 1;
END_IF;
IF _nCnt < _nWin THEN
    _nCnt := _nCnt + 1;
END_IF;
bFilled := (_nCnt >= _nWin);

(* ---- 复制有效点到排序副本（只取 _nCnt 个）---- *)
FOR _i := 1 TO _nCnt DO
    _afTmp[_i] := _afBuf[_i];
END_FOR;

(* ---- 插入排序（升序），最多 15 元素 ---- *)
FOR _i := 2 TO _nCnt DO
    _fSwap := _afTmp[_i];
    _j := _i - 1;
    WHILE (_j >= 1) AND (_afTmp[_j] > _fSwap) DO
        _afTmp[_j + 1] := _afTmp[_j];
        _j := _j - 1;
    END_WHILE;
    _afTmp[_j + 1] := _fSwap;
END_FOR;

(* ---- 取中位：第 (_nCnt+1)/2 小 ---- *)
_nMed := (_nCnt + 1) / 2;
fOut   := _afTmp[_nMed];
bValid := TRUE;
END_FUNCTION_BLOCK
