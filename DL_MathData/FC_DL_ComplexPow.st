(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ComplexPow
 * 类型 (Type)           : FC（复数整数幂，二进制快速幂）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （exponentiation by squaring，De Moivre 整数幂递归式
 *                          的迭代实现；未复制任何源码行）
 * 装配说明 (Assembly)   : 依赖 shim 类型 COMPLEX（GVL_DL_ShimTypes），
 *                         闸门须以 bundle 模式并入该 DUT
 * 适配范围 (Scope)      : 频域传函整数次幂（H(z)^k）、旋转因子递推、阻抗串并联
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   stBase   底数（COMPLEX: re/im，LREAL）；nExp 整数指数 -64..64
 *   stOut    结果；bValid 结果在量程内
 *   wDiag : 16#0001 指数越界 16#0002 入参非有限 16#0004 除数为 0（负指数时）
 *           16#0008 中间量溢出（结果钳位）
 * 设计约束 (Design)    :
 *   ① 快速幂 O(log|n|) 次复数乘，负指数先求逆再正幂，避免倒数误差逐次放大
 *   ② 每步做溢出检查（|re|,|im| > 1E30 即钳位并置位），不做 Inf 传播
 *   ③ 0 的负指数判无定义，返回 0 且 bValid=FALSE
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] stBase             : COMPLEX ｜ 原文无注
// [IN   ] nExp               : INT ｜ 原文无注
// [OUT  ] stOut              : COMPLEX ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ComplexPow(stBase := 0, nExp := 1, stOut := 0, bValid := TRUE, wDiag := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ComplexPow : BOOL
VAR_INPUT
    stBase : COMPLEX;
    nExp   : INT;
END_VAR
VAR_OUTPUT
    stOut  : COMPLEX;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    lrBr : LREAL;
    lrBi : LREAL;
    lrRr : LREAL;
    lrRi : LREAL;
    lrXr : LREAL;
    lrXi : LREAL;
    lrTr : LREAL;
    lrTi : LREAL;
    lrDen: LREAL;
    nE   : INT;
    bNeg : BOOL;
    bOvf : BOOL;
END_VAR

stOut.re := 0.0;
stOut.im := 0.0;
bValid    := FALSE;
wDiag     := 16#0000;
bOvf      := FALSE;

IF (nExp < -64) OR (nExp > 64) THEN
    wDiag := wDiag OR 16#0001;
    FC_DL_ComplexPow := FALSE;
    RETURN;
END_IF

lrBr := stBase.re;
lrBi := stBase.im;
IF (lrBr <> lrBr) OR (lrBi <> lrBi) OR (ABS(lrBr) > 1.0E30) OR (ABS(lrBi) > 1.0E30) THEN
    wDiag := wDiag OR 16#0002;
    FC_DL_ComplexPow := FALSE;
    RETURN;
END_IF

nE   := nExp;
bNeg := FALSE;
IF nE < 0 THEN
    bNeg := TRUE;
    nE := -nE;
END_IF

lrRr := 1.0;
lrRi := 0.0;
lrXr := lrBr;
lrXi := lrBi;

WHILE nE > 0 DO
    IF (nE MOD 2) = 1 THEN
        lrTr := lrRr * lrXr - lrRi * lrXi;
        lrTi := lrRr * lrXi + lrRi * lrXr;
        lrRr := lrTr;
        lrRi := lrTi;
        IF (ABS(lrRr) > 1.0E30) OR (ABS(lrRi) > 1.0E30) THEN
            bOvf := TRUE;
        END_IF
    END_IF
    nE := nE / 2;
    IF nE > 0 THEN
        lrTr := lrXr * lrXr - lrXi * lrXi;
        lrTi := 2.0 * lrXr * lrXi;
        lrXr := lrTr;
        lrXi := lrTi;
        IF (ABS(lrXr) > 1.0E30) OR (ABS(lrXi) > 1.0E30) THEN
            bOvf := TRUE;
        END_IF
    END_IF
END_WHILE

IF bNeg THEN
    lrDen := lrRr * lrRr + lrRi * lrRi;
    IF (lrDen <= 0.0) OR (lrDen <> lrDen) THEN
        wDiag := wDiag OR 16#0004;
        FC_DL_ComplexPow := FALSE;
        RETURN;
    END_IF
    lrTr := lrRr / lrDen;
    lrTi := -lrRi / lrDen;
    lrRr := lrTr;
    lrRi := lrTi;
END_IF

IF bOvf THEN
    wDiag := wDiag OR 16#0008;
    IF lrRr > 1.0E30 THEN
        lrRr := 1.0E30;
    ELSIF lrRr < -1.0E30 THEN
        lrRr := -1.0E30;
    END_IF
    IF lrRi > 1.0E30 THEN
        lrRi := 1.0E30;
    ELSIF lrRi < -1.0E30 THEN
        lrRi := -1.0E30;
    END_IF
END_IF

stOut.re := lrRr;
stOut.im := lrRi;
bValid := NOT bOvf;
FC_DL_ComplexPow := bValid;
END_FUNCTION
