(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InterpHermite1D
 * 类型 (Type)           : FC（一维三次 Hermite 插值，带端点斜率）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （cubic Hermite interpolation，Charles Hermite 1878；
 *                          h00/h10/h01/h11 基函数标准式；未复制任何源码行）
 * 适配范围 (Scope)      : 有斜率信息的曲线过点插值（工艺曲线、凸轮型线），
 *                         比线性插值 C1 连续，无 Runge 振荡（分段的固有优点）
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   afX/afY/afM  断点、函数值、断点处斜率（三数组等长，x 严格升序）；nCount 2..64
 *   fP           查询点；fOut 插值结果；nSeg 所在段下标
 *   bExtrap      越界是否线性外推（FALSE 取端点值并置诊断）
 *   bValid       成功
 *   wDiag : 16#0001 点数非法 16#0002 含非有限元 16#0004 断点非严格升序
 *           16#0008 查询点越界
 * 设计约束 (Design)    :
 *   ① 二分定位段，段内 t=(p-x0)/h，h<=0 时判非法（防除零）
 *   ② 基函数：y = h00·y0 + h10·h·m0 + h01·y1 + h11·h·m1（斜率乘 h 才是无量纲）
 *   ③ 越界按 bExtrap 决定外推或钳端点，诊断位不因外推而不置
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nCount             : INT ｜ 原文无注
// [IN   ] fP                 : REAL ｜ 原文无注
// [IN   ] bExtrap            : BOOL := FALSE ｜ 原文无注
// [INOUT] afX                : ARRAY[0..63] OF REAL ｜ 原文无注
// [INOUT] afY                : ARRAY[0..63] OF REAL ｜ 原文无注
// [INOUT] afM                : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] nSeg               : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_InterpHermite1D(nCount := 1, fP := 1.0, bExtrap := TRUE, afX := aRef, afY := aRef, afM := aRef);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_InterpHermite1D : BOOL
VAR_IN_OUT
    afX : ARRAY[0..63] OF REAL;
    afY : ARRAY[0..63] OF REAL;
    afM : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    nCount  : INT;
    fP      : REAL;
    bExtrap : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    fOut   : REAL;
    nSeg   : INT;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    i     : INT;
    n     : INT;
    lo    : INT;
    hi    : INT;
    mid   : INT;
    lrP   : LREAL;
    lrH   : LREAL;
    lrT   : LREAL;
    lrT2  : LREAL;
    lrT3  : LREAL;
    lrH00 : LREAL;
    lrH10 : LREAL;
    lrH01 : LREAL;
    lrH11 : LREAL;
    lrO   : LREAL;
    bMon  : BOOL;
END_VAR

fOut   := 0.0;
nSeg   := -1;
bValid := FALSE;
wDiag  := 16#0000;

IF (nCount < 2) OR (nCount > 64) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_InterpHermite1D := FALSE;
    RETURN;
END_IF
n := nCount;

bMon := TRUE;
FOR i := 0 TO n - 1 DO
    IF (afX[i] <> afX[i]) OR (afY[i] <> afY[i]) OR (afM[i] <> afM[i])
       OR (afX[i] > 1.0E30) OR (afX[i] < -1.0E30) THEN
        wDiag := wDiag OR 16#0002;
        bMon := FALSE;
    END_IF
    IF (i > 0) AND (afX[i] <= afX[i - 1]) THEN
        wDiag := wDiag OR 16#0004;
        bMon := FALSE;
    END_IF
END_FOR
IF NOT bMon THEN
    FC_DL_InterpHermite1D := FALSE;
    RETURN;
END_IF

IF (fP <> fP) OR (fP > 1.0E30) OR (fP < -1.0E30) THEN
    wDiag := wDiag OR 16#0002;
    FC_DL_InterpHermite1D := FALSE;
    RETURN;
END_IF
lrP := REAL_TO_LREAL(fP);

IF (lrP < REAL_TO_LREAL(afX[0])) OR (lrP > REAL_TO_LREAL(afX[n - 1])) THEN
    wDiag := wDiag OR 16#0008;
    IF NOT bExtrap THEN
        IF lrP < REAL_TO_LREAL(afX[0]) THEN
            fOut := afY[0];
            nSeg := 0;
        ELSE
            fOut := afY[n - 1];
            nSeg := n - 2;
        END_IF
        bValid := TRUE;
        FC_DL_InterpHermite1D := TRUE;
        RETURN;
    END_IF
    IF lrP < REAL_TO_LREAL(afX[0]) THEN
        lo := 0;
    ELSE
        lo := n - 2;
    END_IF
ELSE
    lo := 0;
    hi := n - 1;
    WHILE hi - lo > 1 DO
        mid := (lo + hi) / 2;
        IF REAL_TO_LREAL(afX[mid]) <= lrP THEN
            lo := mid;
        ELSE
            hi := mid;
        END_IF
    END_WHILE
END_IF

nSeg := lo;
lrH := REAL_TO_LREAL(afX[lo + 1]) - REAL_TO_LREAL(afX[lo]);
IF lrH <= 0.0 THEN
    wDiag := wDiag OR 16#0004;
    FC_DL_InterpHermite1D := FALSE;
    RETURN;
END_IF

lrT  := (lrP - REAL_TO_LREAL(afX[lo])) / lrH;
lrT2 := lrT * lrT;
lrT3 := lrT2 * lrT;

lrH00 :=  2.0 * lrT3 - 3.0 * lrT2 + 1.0;
lrH10 :=        lrT3 - 2.0 * lrT2 + lrT;
lrH01 := -2.0 * lrT3 + 3.0 * lrT2;
lrH11 :=        lrT3 -        lrT2;

lrO := lrH00 * REAL_TO_LREAL(afY[lo])
     + lrH10 * lrH * REAL_TO_LREAL(afM[lo])
     + lrH01 * REAL_TO_LREAL(afY[lo + 1])
     + lrH11 * lrH * REAL_TO_LREAL(afM[lo + 1]);

IF (lrO <> lrO) OR (ABS(lrO) > 1.0E30) THEN
    IF lrO < 0.0 THEN
        lrO := -1.0E30;
    ELSE
        lrO := 1.0E30;
    END_IF;
    wDiag := wDiag OR 16#0002;
END_IF

fOut   := LREAL_TO_REAL(lrO);
bValid := TRUE;
FC_DL_InterpHermite1D := TRUE;
END_FUNCTION
