(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LinearRegression
 * 类型 (Type)           : FC（最小二乘一元线性回归）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （最小二乘正规方程 b=Sxy/Sxx，a=ȳ-b·x̄，R²=1-SSE/SST；
 *                          见回归分析教科书；未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含，仅依赖 IEC 标准运算
 * 适配范围 (Scope)      : 传感器线性度自校、温漂斜率在线估计、
 *                         能耗-产量趋势线、过程漂移预警
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用（无平台依赖）
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   afX/afY 样本对；iCount 样本数 2..64
 *   fSlope 斜率 b；fIntercept 截距 a；fR2 决定系数；fRmse 残差均方根
 *   bValid 结果可信；wDiag 诊断字（16#0001 样本不足 16#0002 x 全等 16#0004 非有限样本）
 * 设计约束 (Design)     :
 *   ① 全量累加用 LREAL，避免 64 点累加在 REAL 下的精度塌陷
 *   ② Sxx==0（x 全等）时斜率无定义，置 bValid=FALSE，不返回假斜率
 *   ③ SST==0（y 全等）时 R² 约定为 1.0（完全拟合常量）
 *   ④ 非有限样本直接剔除并计数，不影响其余点
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R116
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] iCount             : INT ｜ 原文无注
// [INOUT] afX                : ARRAY[0..63] OF REAL ｜ 原文无注
// [INOUT] afY                : ARRAY[0..63] OF REAL ｜ 原文无注
// [OUT  ] fSlope             : REAL ｜ 原文无注
// [OUT  ] fIntercept         : REAL ｜ 原文无注
// [OUT  ] fR2                : REAL ｜ 原文无注
// [OUT  ] fRmse              : REAL ｜ 原文无注
// [OUT  ] iUsed              : INT ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_LinearRegression(iCount := 1, afX := aRef, afY := aRef, fSlope := 1.0, fIntercept := 1.0, fR2 := 1.0);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LinearRegression : BOOL
VAR_IN_OUT
    afX : ARRAY[0..63] OF REAL;
    afY : ARRAY[0..63] OF REAL;
END_VAR
VAR_INPUT
    iCount : INT;
END_VAR
VAR_OUTPUT
    fSlope     : REAL;
    fIntercept : REAL;
    fR2        : REAL;
    fRmse      : REAL;
    iUsed      : INT;
    bValid     : BOOL;
    wDiag      : WORD;
END_VAR
VAR
    k     : INT;
    n     : LREAL;
    sx    : LREAL;
    sy    : LREAL;
    sxx   : LREAL;
    sxy   : LREAL;
    syy   : LREAL;
    sxx_c : LREAL;
    syy_c : LREAL;
    sxy_c : LREAL;
    sse   : LREAL;
    b     : LREAL;
    a     : LREAL;
    dX    : LREAL;
    dY    : LREAL;
    fP    : LREAL;
    bOk   : BOOL;
    fVx   : REAL;
    fVy   : REAL;
END_VAR

fSlope     := 0.0;
fIntercept := 0.0;
fR2        := 0.0;
fRmse      := 0.0;
iUsed      := 0;
bValid     := FALSE;
wDiag      := 16#0000;
bOk        := TRUE;

IF (iCount < 2) OR (iCount > 64) THEN
    wDiag := wDiag OR 16#0001;
    bOk := FALSE;
END_IF

IF bOk THEN
    n := 0.0;
    sx := 0.0;
    sy := 0.0;
    sxx := 0.0;
    sxy := 0.0;
    syy := 0.0;

    FOR k := 0 TO iCount - 1 DO
        fVx := afX[k];
        fVy := afY[k];
        IF (fVx <> fVx) OR (fVy <> fVy) OR (fVx > 1.0E30) OR (fVx < -1.0E30) OR (fVy > 1.0E30) OR (fVy < -1.0E30) THEN
            wDiag := wDiag OR 16#0004;
        ELSE
            n := n + 1.0;
            sx := sx + fVx;
            sy := sy + fVy;
            sxx := sxx + fVx * fVx;
            sxy := sxy + fVx * fVy;
            syy := syy + fVy * fVy;
        END_IF
    END_FOR

    iUsed := LREAL_TO_INT(n);

    IF n < 2.0 THEN
        wDiag := wDiag OR 16#0001;
    ELSE
        sxx_c := sxx - sx * sx / n;
        syy_c := syy - sy * sy / n;
        sxy_c := sxy - sx * sy / n;

        IF sxx_c <= 1.0E-20 THEN
            wDiag := wDiag OR 16#0002;
        ELSE
            b := sxy_c / sxx_c;
            a := (sy - b * sx) / n;
            fSlope := LREAL_TO_REAL(b);
            fIntercept := LREAL_TO_REAL(a);

            sse := 0.0;
            FOR k := 0 TO iCount - 1 DO
                dX := afX[k];
                dY := afY[k];
                IF (dX = dX) AND (dY = dY) AND (dX < 1.0E30) AND (dX > -1.0E30) AND (dY < 1.0E30) AND (dY > -1.0E30) THEN
                    fP := a + b * dX;
                    sse := sse + (dY - fP) * (dY - fP);
                END_IF
            END_FOR

            fRmse := SQRT(LREAL_TO_REAL(sse / n));

            IF syy_c <= 1.0E-20 THEN
                fR2 := 1.0;
            ELSE
                fR2 := LREAL_TO_REAL(1.0 - sse / syy_c);
            END_IF
            bValid := TRUE;
        END_IF
    END_IF
END_IF

FC_DL_LinearRegression := bValid;
END_FUNCTION
