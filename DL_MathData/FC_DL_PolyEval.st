(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PolyEval
 * 类型 (Type)           : FC（多项式求值 + 一阶导数，Horner 秦九韶法）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （Horner scheme / 秦九韶算法，多项式求值标准式；
 *                          未复制任何源码行）
 * 适配范围 (Scope)      : 传感器线性化曲线（分段多项式）、热电偶查表拟合、增益表插值
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   afC      系数数组，afC[0] 为常数项、afC[nDeg] 为最高次项（升幂约定）
 *   nDeg     次数 1..15（0 次视为常数，直接返回 afC[0]）
 *   fX       自变量；lrY 求值结果；lrDy 一阶导数（Horner 伴随式同遍求出）
 *   bValid   系数有限且次数合法
 *   wDiag : 16#0001 次数非法 16#0002 系数或 x 非有限 16#0008 中间值溢出（已钳位）
 * 设计约束 (Design)    :
 *   ① 升幂入参、降幂计算（Horner），n 次仅 n 次乘加，无幂运算误差
 *   ② 导数用并行 Horner：dy = dy·x + y，与主循环同遍完成，不额外遍历
 *   ③ 结果按 ±1E30 钳位，并在钳位时置诊断位，避免下游 Inf 传播
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nDeg               : INT ｜ 原文无注
// [IN   ] fX                 : REAL ｜ 原文无注
// [INOUT] afC                : ARRAY[0..15] OF REAL ｜ 原文无注
// [OUT  ] lrY                : LREAL ｜ 原文无注
// [OUT  ] lrDy               : LREAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_PolyEval(nDeg := 1, fX := 1.0, afC := aRef, lrY := 1.0, lrDy := 1.0, bValid := TRUE);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PolyEval : BOOL
VAR_IN_OUT
    afC : ARRAY[0..15] OF REAL;
END_VAR
VAR_INPUT
    nDeg : INT;
    fX   : REAL;
END_VAR
VAR_OUTPUT
    lrY     : LREAL;
    lrDy    : LREAL;
    bValid  : BOOL;
    wDiag   : WORD;
END_VAR
VAR
    i     : INT;
    lrX   : LREAL;
    lrYv  : LREAL;
    lrDv  : LREAL;
    fV    : REAL;
    k     : INT;
    bClip : BOOL;
END_VAR

lrY    := 0.0;
lrDy   := 0.0;
bValid := FALSE;
wDiag  := 16#0000;
bClip  := FALSE;

IF (nDeg < 0) OR (nDeg > 15) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_PolyEval := FALSE;
    RETURN;
END_IF

IF (fX <> fX) OR (fX > 1.0E30) OR (fX < -1.0E30) THEN
    wDiag := wDiag OR 16#0002;
    FC_DL_PolyEval := FALSE;
    RETURN;
END_IF

FOR i := 0 TO nDeg DO
    fV := afC[i];
    IF (fV <> fV) OR (fV > 1.0E30) OR (fV < -1.0E30) THEN
        wDiag := wDiag OR 16#0002;
        FC_DL_PolyEval := FALSE;
        RETURN;
    END_IF
END_FOR

lrX := REAL_TO_LREAL(fX);
IF nDeg = 0 THEN
    fV := afC[0];
    lrY := REAL_TO_LREAL(fV);
    lrDy := 0.0;
    bValid := TRUE;
    FC_DL_PolyEval := TRUE;
    RETURN;
END_IF

lrYv := REAL_TO_LREAL(afC[nDeg]);
lrDv := 0.0;
FOR k := 0 TO nDeg - 1 DO
    i := nDeg - 1 - k;
    lrDv := lrDv * lrX + lrYv;
    lrYv := lrYv * lrX + REAL_TO_LREAL(afC[i]);
    IF (ABS(lrYv) > 1.0E30) OR (lrYv <> lrYv) THEN
        lrYv := 1.0E30;
        bClip := TRUE;
    END_IF
    IF (ABS(lrDv) > 1.0E30) OR (lrDv <> lrDv) THEN
        lrDv := 1.0E30;
        bClip := TRUE;
    END_IF
END_FOR

IF bClip THEN
    wDiag := wDiag OR 16#0008;
END_IF

lrY := lrYv;
lrDy := lrDv;
bValid := TRUE;
FC_DL_PolyEval := TRUE;
END_FUNCTION
