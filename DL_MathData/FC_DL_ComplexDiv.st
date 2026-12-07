(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ComplexDiv
 * 类型 (Type)           : FC（复数除法 · Smith 法防溢出）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开定义
 *                         （a/b 分子分母同乘共轭为复数标准定义；除数归一化
 *                          防溢出的形式见数值分析通行做法，未复制任何源码行）
 * 装配说明 (Assembly)   : 依赖 DL_Base.GVL_DL_ShimTypes 的 COMPLEX DUT，
 *                         bundle 编译单元（stub + shim + 本件）
 * 适配范围 (Scope)      : 阻抗分压、频域传递函数相除、复导纳换算
 * 平台映射 (Porting)    :
 *   CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop : shim COMPLEX + 标准算术
 * 端口语义 (Interface)  :
 *   stA 被除数；stB 除数；stOut 商
 *   bValid FALSE = 除数为零 / 入参非有限 / 结果溢出
 *   wDiag : 16#0002 入参非有限 16#0010 除数为零 16#0004 结果溢出
 * 设计约束 (Design)     :
 *   ① 分母 |b|² 先按 max(|br|,|bi|) 归一化，避开 br²+bi² 的中间溢出
 *   ② 除数为零不返回 Inf：置诊断位、输出 0、bValid=FALSE
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R117
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] stA                : COMPLEX ｜ 原文无注
// [IN   ] stB                : COMPLEX ｜ 原文无注
// [OUT  ] stOut              : COMPLEX ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ComplexDiv(stA := 0, stB := 0, stOut := 0, bValid := TRUE, wDiag := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ComplexDiv : BOOL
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
    lrS  : LREAL;
    lrNr : LREAL;
    lrNi : LREAL;
    lrRe : LREAL;
    lrIm : LREAL;
    lrAb : LREAL;
    lrBb : LREAL;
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
    FC_DL_ComplexDiv := FALSE;
    RETURN;
END_IF

(* 除数归零判定（含极小数） *)
lrAb := lrBr;
IF lrAb < 0.0 THEN
    lrAb := -lrAb;
END_IF
lrBb := lrBi;
IF lrBb < 0.0 THEN
    lrBb := -lrBb;
END_IF
IF (lrAb < 1.0E-30) AND (lrBb < 1.0E-30) THEN
    wDiag := 16#0010;
    FC_DL_ComplexDiv := FALSE;
    RETURN;
END_IF

(* 归一化除数，避免 br²+bi² 溢出 *)
IF lrAb > lrBb THEN
    lrS := lrAb;
ELSE
    lrS := lrBb;
END_IF
lrBr := lrBr / lrS;
lrBi := lrBi / lrS;
lrAr := lrAr / lrS;
lrAi := lrAi / lrS;

lrNr := lrAr * lrBr + lrAi * lrBi;
lrNi := lrAi * lrBr - lrAr * lrBi;
lrS  := lrBr * lrBr + lrBi * lrBi;

lrRe := lrNr / lrS;
lrIm := lrNi / lrS;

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
    stOut.re := lrRe;
    stOut.im := lrIm;
    FC_DL_ComplexDiv := FALSE;
    RETURN;
END_IF

stOut.re := lrRe;
stOut.im := lrIm;
bValid := TRUE;
FC_DL_ComplexDiv := TRUE;
END_FUNCTION
