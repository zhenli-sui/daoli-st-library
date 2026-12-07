(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MapRange
 * 类型 (Type)           : FC（线性标度变换：工程值 ⇄ 原始值，含钳位与反向映射）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （linear scaling / 量程换算，仪表工程通用语义；
 *                          未复制任何源码行）
 * 适配范围 (Scope)      : AI 通道 4~20mA 转工程量、设定值百分比换算、反向作用映射
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   fIn                     输入原值
 *   fInLo/fInHi             输入量程（允许 fInLo > fInHi 实现反向）
 *   fOutLo/fOutHi           输出量程（可反向）
 *   bClamp                  真：输出钳在 [min(fOutLo,fOutHi), max(...)]
 *   bRejectOutOfRange       真：输入超量程时不外推，直接钳到端点并置诊断
 *   fOut                    输出；bOutOfRange 输入是否超量程
 *   wDiag : 16#0001 输入量程跨度为 0（除零保护，输出取 fOutLo）
 *           16#0002 输入非有限 16#0004 输入超量程
 * 设计约束 (Design)    :
 *   ① 先算归一化比例再乘输出跨度，量程反向（Lo>Hi）自动得到反向映射
 *   ② 跨度判定用相对阈值（1E-12 × max(|lo|,|hi|)），浮点量程不误判为 0
 *   ③ 超量程时按 bRejectOutOfRange / bClamp 两级策略，诊断位始终如实置位
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fIn                : REAL ｜ 原文无注
// [IN   ] fInLo              : REAL ｜ 原文无注
// [IN   ] fInHi              : REAL ｜ 原文无注
// [IN   ] fOutLo             : REAL := 0.0 ｜ 原文无注
// [IN   ] fOutHi             : REAL := 100.0 ｜ 原文无注
// [IN   ] bClamp             : BOOL := TRUE ｜ 原文无注
// [IN   ] bRejectOutOfRange  : BOOL := FALSE ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] bOutOfRange        : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_MapRange(fIn := 1.0, fInLo := 1.0, fInHi := 1.0, fOutLo := 1.0, fOutHi := 1.0, bClamp := TRUE);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MapRange : BOOL
VAR_INPUT
    fIn               : REAL;
    fInLo             : REAL;
    fInHi             : REAL;
    fOutLo            : REAL := 0.0;
    fOutHi            : REAL := 100.0;
    bClamp            : BOOL := TRUE;
    bRejectOutOfRange : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    fOut        : REAL;
    bOutOfRange : BOOL;
    bValid      : BOOL;
    wDiag       : WORD;
END_VAR
VAR
    lrSpan  : LREAL;
    lrTol   : LREAL;
    lrT     : LREAL;
    lrOut   : LREAL;
    lrLo    : LREAL;
    lrHi    : LREAL;
    bLo     : BOOL;
    bHi     : BOOL;
END_VAR

fOut        := 0.0;
bOutOfRange := FALSE;
bValid      := FALSE;
wDiag       := 16#0000;

IF (fIn <> fIn) OR (fIn > 1.0E30) OR (fIn < -1.0E30)
   OR (fInLo <> fInLo) OR (fInHi <> fInHi) THEN
    wDiag := wDiag OR 16#0002;
    fOut := fOutLo;
    FC_DL_MapRange := FALSE;
    RETURN;
END_IF

lrSpan := REAL_TO_LREAL(fInHi) - REAL_TO_LREAL(fInLo);
lrTol  := 1.0E-12 * MAX(ABS(REAL_TO_LREAL(fInLo)), ABS(REAL_TO_LREAL(fInHi)));
IF lrTol <= 0.0 THEN
    lrTol := 1.0E-12;
END_IF

IF ABS(lrSpan) <= lrTol THEN
    wDiag := wDiag OR 16#0001;
    fOut := fOutLo;
    FC_DL_MapRange := FALSE;
    RETURN;
END_IF

lrT := (REAL_TO_LREAL(fIn) - REAL_TO_LREAL(fInLo)) / lrSpan;

IF lrT < 0.0 THEN
    bOutOfRange := TRUE;
ELSIF lrT > 1.0 THEN
    bOutOfRange := TRUE;
END_IF

IF bOutOfRange THEN
    wDiag := wDiag OR 16#0004;
    IF bRejectOutOfRange THEN
        IF lrT < 0.0 THEN
            lrT := 0.0;
        ELSE
            lrT := 1.0;
        END_IF
    END_IF
END_IF

lrOut := REAL_TO_LREAL(fOutLo) + lrT * (REAL_TO_LREAL(fOutHi) - REAL_TO_LREAL(fOutLo));

IF bClamp THEN
    lrLo := MIN(REAL_TO_LREAL(fOutLo), REAL_TO_LREAL(fOutHi));
    lrHi := MAX(REAL_TO_LREAL(fOutLo), REAL_TO_LREAL(fOutHi));
    IF lrOut < lrLo THEN
        lrOut := lrLo;
    ELSIF lrOut > lrHi THEN
        lrOut := lrHi;
    END_IF
END_IF

IF ABS(lrOut) > 1.0E30 THEN
    IF lrOut > 0.0 THEN
        lrOut := 1.0E30;
    ELSE
        lrOut := -1.0E30;
    END_IF
END_IF

fOut   := LREAL_TO_REAL(lrOut);
bValid := TRUE;
FC_DL_MapRange := TRUE;
END_FUNCTION
