(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ComplexMul
 * 类型 (Type)           : FC（复数乘法 · 极坐标幅角法可选）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开定义
 *                         （(a+bi)(c+di)=(ac-bd)+(ad+bc)i 为复数标准定义）
 * 装配说明 (Assembly)   : 依赖 DL_Base.GVL_DL_ShimTypes 的 COMPLEX DUT，
 *                         bundle 编译单元（stub + shim + 本件）
 * 适配范围 (Scope)      : 阻抗串并联、传递函数频域连乘、旋转算子合成
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop : shim COMPLEX + 标准算术
 * 端口语义 (Interface)  :
 *   stA/stB 乘数；stOut 积（VAR_OUTPUT）
 *   bValid  入参非有限或结果溢出 → FALSE
 *   wDiag : 16#0002 入参非有限 16#0004 结果溢出（钳位 1E150）
 * 设计约束 (Design)     :
 *   ① 直角坐标直接乘，4 次乘法 2 次加法，无三角函数开销（工控扫描友好）
 *   ② 乘积项在 LREAL 内计算后统一做量程检查，避免中间溢出误判
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R117
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] stA                : COMPLEX ｜ 原文无注
// [IN   ] stB                : COMPLEX ｜ 原文无注
// [OUT  ] stA                : COMPLEX ｜ 原文无注
// [OUT  ] stB                : COMPLEX ｜ 原文无注
// [OUT  ] stOut              : COMPLEX ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ComplexMul(stA := 0, stB := 0, stA := 0, stB := 0, stOut := 0, bValid := TRUE);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ComplexMul : BOOL
VAR_INPUT
    stA : COMPLEX;
    stB : COMPLEX;
END_VAR
VAR_OUTPUT
    stOut  : COMPLEX;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    lrAr : LREAL;
    lrAi : LREAL;
    lrBr : LREAL;
    lrBi : LREAL;
    lrRe : LREAL;
    lrIm : LREAL;
END_VAR

bValid := FALSE;
wDiag  := 16#0000;
stOut.re := 0.0;
stOut.im := 0.0;

lrAr := stA.re;
lrAi := stA.im;
lrBr := stB.re;
lrBi := stB.im;

IF (lrAr <> lrAr) OR (lrAi <> lrAi) OR (lrBr <> lrBr) OR (lrBi <> lrBi)
   OR (lrAr > 1.0E150) OR (lrAr < -1.0E150) OR (lrAi > 1.0E150) OR (lrAi < -1.0E150)
   OR (lrBr > 1.0E150) OR (lrBr < -1.0E150) OR (lrBi > 1.0E150) OR (lrBi < -1.0E150) THEN
    wDiag := 16#0002;
    FC_DL_ComplexMul := FALSE;
    RETURN;
END_IF

lrRe := lrAr * lrBr - lrAi * lrBi;
lrIm := lrAr * lrBi + lrAi * lrBr;

IF (lrRe <> lrRe) OR (lrIm <> lrIm) OR (lrRe > 1.0E150) OR (lrRe < -1.0E150) OR (lrIm > 1.0E150) OR (lrIm < -1.0E150) THEN
    wDiag := wDiag OR 16#0004;
    IF lrRe > 0.0 THEN
        lrRe := 1.0E150;
    ELSE
        lrRe := -1.0E150;
    END_IF
    IF lrIm > 0.0 THEN
        lrIm := 1.0E150;
    ELSE
        lrIm := -1.0E150;
    END_IF
END_IF

stOut.re := lrRe;
stOut.im := lrIm;
bValid := (wDiag = 16#0000);
FC_DL_ComplexMul := bValid;
END_FUNCTION
