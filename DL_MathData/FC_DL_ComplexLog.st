(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ComplexLog
 * 类型 (Type)           : FC（复数主值对数 log(z)）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：principal logarithm ln|z| + j·arg(z)；模按最大分量归一化计算
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 频域极点/零点分析、复增益换算 dB 与相角
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : cIn 复数；cOut 主值对数；fAbs 模；bValid；wDiag 16#0001 零复数无定义
 * 设计约束 (Design)     : ① 模用 max 分量归一化（同 ComplexAbs 口径）防 re²+im² 中间溢出；② 零复数返回 0 并置诊断，不返回 -Inf；③ 辐角 ATAN2 全象限
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] cIn                : COMPLEX ｜ 原文无注
// [OUT  ] cOut               : COMPLEX ｜ 原文无注
// [OUT  ] fAbs               : LREAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ComplexLog(cIn := 0, cOut := 0, fAbs := 1.0, bValid := TRUE, wDiag := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ComplexLog : BOOL
VAR_INPUT
    cIn : COMPLEX;
END_VAR
VAR_OUTPUT
    cOut   : COMPLEX;
    fAbs   : LREAL;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    fM : LREAL;
    fN : LREAL;
    fR : LREAL;
    fI : LREAL;
END_VAR
bValid := FALSE;
wDiag := 0;
fR := cIn.re;
fI := cIn.im;
IF (ABS(fR) = 0.0) AND (ABS(fI) = 0.0) THEN
    cOut.re := 0.0;
    cOut.im := 0.0;
    fAbs := 0.0;
    wDiag := 16#0001;
ELSE
    fM := ABS(fR);
    IF ABS(fI) > fM THEN
        fM := ABS(fI);
    END_IF
    fN := fR / fM;
    fAbs := fM * SQRT(fN * fN + (fI / fM) * (fI / fM));
    cOut.re := LN(fAbs);
    cOut.im := ATAN2(fI, fR);
    bValid := TRUE;
END_IF
FC_DL_ComplexLog := bValid;
END_FUNCTION
